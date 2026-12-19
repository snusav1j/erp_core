
class OrderComplexityAllocationsController < ApplicationController
  def index
    @grouped_allocations = build_grouped_allocations
  end

  def move_order_estimated_date
    @order = Order.find(params[:order][:id])
    @new_estimated_date = params[:order][:estimated_date]
    @from_order = params[:from_order] == 'true'

    @success = OrderComplexityAllocation.update_order_estimated_date!(order: @order, new_date: @new_estimated_date)

    if !@from_order
      @grouped_allocations = build_grouped_allocations if @success
    else
      @order = @order.reload
      setup_crud_breadcrumbs(@order)
    end

    flash.now[:danger] = { description: @order.errors.full_messages.join(', ') } unless @success || @order.errors.empty?

    respond_to :js
  rescue StandardError => e
    flash.now[:danger] = { description: e.message }
    @success = false
    respond_to :js
  end

  def move_order_estimated_date_modal
    @order = Order.find(params[:id])
    @from_order = params[:from_order]

    respond_to :js
  end

  private

  def build_grouped_allocations
    OrderComplexityAllocation.get_grouped
  end
end
