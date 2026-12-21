module FilteredIndex
  extend ActiveSupport::Concern

  def index
    saved = current_user.user_setting&.table_filters&.dig(controller_name) || {}
    @filters = saved.slice(*self.class::FILTER_KEYS.map(&:to_s))
    load_filtered_index
    respond_to do |format|
      format.html
      format.js { render 'shared/filter' }
    end
  end

  def filter
    @filters = params.fetch(:filters, {}).permit(*self.class::FILTER_KEYS).to_h
                     .transform_values { |value| value.to_s.strip }.compact_blank
    load_filtered_index
    UserSetting.save_filters!(current_user, controller_name, @filters)
    respond_to do |format|
      format.js { render 'shared/filter' }
      format.html { redirect_to url_for(action: :index), status: :see_other }
    end
  end

  private

  def load_filtered_index
    @records = filtered_records
  end

  def search_pattern
    "%#{ApplicationRecord.sanitize_sql_like(@filters['q'])}%"
  end
end
