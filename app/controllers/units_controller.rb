class UnitsController < ApplicationController

  def index
    @units = Unit.all
  end

  def show
    @unit = Unit.find(params[:id])
  end

  def new_modal
    @unit = Unit.new
    respond_to :js
  end

  def edit_modal
    @unit = Unit.find(params[:id])
    respond_to :js
  end

  def create
    @unit = Unit.new(unit_params)
    @created = save_with_toastr(@unit)

    @units = Unit.all if @created
    respond_to :js
  end

  def update
    @unit = Unit.find(params[:id])
    @updated = update_with_toastr(@unit, unit_params)

    @units = Unit.all if @updated
    respond_to :js
  end

  def destroy
    @unit = Unit.find(params[:id])
    @destroyed = destroy_with_toastr(@unit)

    @units = Unit.all if @destroyed
    respond_to :js
  end

  private

  def unit_params
    params.require(:unit).permit(:name, :short_name)
  end

end