class OrderComplexityAllocationsController < ApplicationController
  include FilteredIndex

  FILTER_KEYS = %i[production_area_id].freeze

  before_action :set_order, except: [:index, :filter]
  skip_after_action :save_last_page, only: :preview

  def move_order_estimated_date_modal
    first_visible_day = Date.current.beginning_of_month
    @other_load = OrderComplexityAllocation.daily_load(@order, from: first_visible_day)
    @order_load = @order.complexity_allocations.where(allocation_date: first_visible_day..)
                        .pluck(:allocation_date, :complexity).to_h
    respond_to :js
  end

  def preview
    @start_date = requested_date
    @daily_load = OrderComplexityAllocation.daily_load(@order)
    @portions = OrderComplexityAllocation.plan(@order, start_date: @start_date, load: @daily_load)
    @bookings = OrderComplexityAllocation.other_bookings(@order)
                                         .where(allocation_date: @portions.keys.first)
                                         .includes(order: :client).order(:id)
    render partial: 'preview'
  rescue Date::Error, OrderComplexityAllocation::SchedulingError => e
    render plain: e.message, status: :unprocessable_entity
  end

  def move_order_estimated_date
    @success = OrderComplexityAllocation.update_order_estimated_date!(
      order: @order, new_date: requested_date, expected: params.require(:expected)
    )
    if @success
      setup_crud_breadcrumbs(@order) if params[:source] == 'show'
    else
      @error = @order.errors.full_messages.to_sentence
    end
    respond_to :js
  rescue Date::Error, ActiveRecord::RecordInvalid => e
    @error = e.message
    respond_to :js
  end

  private

  def set_order
    @order = Order.find(params[:id])
  end

  def requested_date
    return if params[:automatic] == '1'

    Date.iso8601(params[:start_date].to_s)
  end

  def load_filtered_index
    area_id = params[:production_area_id] if action_name == 'index' || params.key?(:per_page)
    load_schedule(area_id || @filters['production_area_id'])
  end

  def load_schedule(area_id)
    @areas = ProductionArea.order(:name)
    @area = @areas.find_by(id: area_id) if area_id.present?
    @filters = @area ? { 'production_area_id' => @area.id.to_s } : {}
    @schedules = (@area ? [@area] : @areas).index_with { {} }
    allocations = @area ? @area.complexity_allocations : OrderComplexityAllocation.all
    dates = paginate_records(allocations.select(:allocation_date).distinct.order(:allocation_date))
    bookings = sorted_records(allocations.where(allocation_date: dates.pluck(:allocation_date)))
    bookings.get_grouped.sort.each do |date, entries|
      entries.group_by { |entry| entry.order.production_area }.each do |area, items|
        @schedules[area][date] = items
      end
    end
  end
end
