class ProductionAreasController < ApplicationController

  include FilteredIndex

  FILTER_KEYS = [
    # :q
  ].freeze

  def new_modal
    @production_area = ProductionArea.new
    respond_to :js
  end

  def edit_modal
    @production_area = ProductionArea.find(params[:id])
    respond_to :js
  end

  def create
    @production_area = ProductionArea.new(production_area_params)
    @created = save_with_toastr(@production_area)

    respond_to :js
  end

  def update
    @production_area = ProductionArea.find(params[:id])
    @production_area.with_lock do
      @updated = update_with_toastr(@production_area, production_area_params)
    end

    respond_to :js
  end

  def destroy
    @production_area = ProductionArea.find(params[:id])
    @destroyed = destroy_with_toastr(@production_area)

    respond_to :js
  end

  private

  def paginate_index?
    false
  end

  def filtered_records
    return ProductionArea.all unless @filters['q']

    ProductionArea.where('name ILIKE ?', search_pattern)
  end

  def production_area_params
    params.require(:production_area).permit(:name, :max_daily_load, :reserved_percent)
  end

end
