
class ProductsController < ApplicationController

  def index
    @products = Product.includes(:unit).all
  end

  def show
    @product = Product.find(params[:id])
  end

  def new_modal
    @product = Product.new
    @units = Unit.all
    @warehouses = Warehouse.all
    respond_to :js
  end

  def edit_modal
    @product = Product.find(params[:id])
    @units = Unit.all
    respond_to :js
  end

  def create
    @product = Product.new
    @created = @product.create_product(**product_params.to_h.symbolize_keys)

    @products = Product if @created
    respond_to :js
  end

  def update
    @product = Product.find(params[:id])
    @updated = update_with_toastr(@product, update_product_params)

    @products = Product if @updated
    respond_to :js
  end

  def destroy
    @product = Product.find(params[:id])
    @destroyed = destroy_with_toastr(@product)

    @products = Product if @destroyed
    respond_to :js
  end

  private

  def product_params
    params.require(:product).permit(:article, :name, :unit_id, :material, :texture_main, :texture_internal, :texture_external, :warehouse_id, :count, :create_movement)
  end

  def update_product_params
    params.require(:product).permit(:article, :name, :unit_id, :material, :texture_main, :texture_internal, :texture_external)
  end

end
