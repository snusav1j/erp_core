module FilteredIndex
  extend ActiveSupport::Concern

  def index
    no_store
    load_saved_filters
    load_filtered_index
    if @saved_settings != table_settings && @filters == @stored_filters
      UserSetting.save_filters!(current_user, controller_name, table_settings, previous: @saved_settings)
    end
    respond_to do |format|
      format.html
      format.js { render 'shared/filter' }
    end
  end

  def filter
    if params.key?(:per_page)
      return head :unprocessable_entity unless paginate_index? && save_page_size
      load_saved_filters
    else
      submitted = params.fetch(:filters, {}).permit(*self.class::FILTER_KEYS).to_h
      @filters = params[:reset] == '1' ? {} : valid_filters(submitted)
    end
    load_filtered_index
    UserSetting.save_filters!(current_user, controller_name, table_settings)
    respond_to do |format|
      format.js { render 'shared/filter' }
      format.html { redirect_to url_for(action: :index), status: :see_other }
    end
  end

  private

  def save_page_size
    size = params[:per_page]
    return false unless ApplicationRecord::PER_PAGE_COLLECTION.map(&:to_s).include?(size)

    current_user.with_lock do
      settings = current_user.user_setting || current_user.build_user_setting
      settings.set_table_per_page(controller_name.classify, size)
    end
  end

  def load_saved_filters
    @saved_settings = current_user.user_setting&.table_filters&.dig(controller_name) || {}
    saved = @saved_settings.except('page')
    @filters = valid_filters(saved)
    @stored_filters = @filters
    @saved_page = @saved_settings['page'] if @filters == saved
  end

  def table_settings
    @page.to_i > 1 ? @filters.merge('page' => @page) : @filters
  end

  def load_filtered_index
    records = sorted_records(filtered_records).order(id: :desc)
    if paginate_index?
      @records = paginate_records(records)
    else
      @records = records.load
      @total_count = @records.size
    end
  end

  def paginate_index?
    true
  end

  def paginate_records(records)
    @per_page = current_user.user_setting&.get_table_per_page(controller_name.classify) || ApplicationRecord::PER_PAGE
    @total_count = records.count
    @total_pages = [@total_count.fdiv(@per_page).ceil, 1].max
    requested = action_name == 'index' ? params.fetch(:page, @saved_page) : 1
    @page = requested.to_s.to_i.clamp(1, @total_pages)
    records.page(@page).per(@per_page)
  end

  def sorted_records(records)
    sorting = TableSort.new(records, params[:sort], params[:direction])
    @sort_params = sorting.params
    sorting.apply
  end

  def valid_filters(values)
    filters = values.slice(*self.class::FILTER_KEYS.map(&:to_s))
                    .transform_values { |value| value.to_s.strip }.compact_blank

    filters.select do |key, value|
      next false if key.end_with?('_id') && !value.match?(/\A[1-9]\d*\z/)

      case key
      when 'manager_id'
        @filter_manager = User.find_by(id: value)
      when 'production_area_id'
        ProductionArea.exists?(id: value)
      when 'client_type_id'
        ClientType.exists?(id: value)
      when 'order_status', 'payment_status', 'complexity_type'
        Order.defined_enums.fetch(key).key?(value)
      else
        true
      end
    end
  end

  def search_pattern
    "%#{ApplicationRecord.sanitize_sql_like(@filters['q'])}%"
  end
end
