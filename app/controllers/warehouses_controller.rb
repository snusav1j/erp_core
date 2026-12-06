class WarehousesController < ApplicationController

  def index
    @warehouses = Warehouse.all
  end

  def show
    @warehouse = Warehouse.find(params[:id])
  end

  def new_modal
    @warehouse = Warehouse.new
    respond_to :js
  end

  def edit_modal
    @warehouse = Warehouse.find(params[:id])
    respond_to :js
  end

  def create
    @warehouse = Warehouse.new(warehouse_params)
    @created = save_with_toastr(@warehouse)

    @warehouses = Warehouse.all if @created
    respond_to :js
  end

  def update
    @warehouse = Warehouse.find(params[:id])
    @updated = update_with_toastr(@warehouse, warehouse_params)

    @warehouses = Warehouse.all if @updated
    respond_to :js
  end

  def destroy
    @warehouse = Warehouse.find(params[:id])
    @destroyed = destroy_with_toastr(@warehouse)

    @warehouses = Warehouse.all if @destroyed
    respond_to :js
  end

  private

  def warehouse_params
    params.require(:warehouse).permit(:name, :address)
  end

end