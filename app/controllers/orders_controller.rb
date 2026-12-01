class OrdersController < ApplicationController

  def index
    @orders = Order.all
  end

  def show
    @order = Order.find(params[:id])
  end

  def new_modal
    @order = Order.new(client_id: params[:client_id])
    respond_to :js
  end

  def edit_modal
    @order = Order.find(params[:id])
    respond_to :js
  end

  def create
    @order = Order.new(order_params)
    @created = save_with_toastr(@order)

    @orders = Order.all if @created
    respond_to :js
  end

  def update
    @order = Order.find(params[:id])
    @updated = update_with_toastr(@order, order_params)

    @orders = Order.all if @updated
    respond_to :js
  end

  def destroy
    @order = Order.find(params[:id])
    @destroyed = destroy_with_toastr(@order)

    @orders = Order.all if @destroyed
    respond_to :js
  end

  private

  def order_params
    params.require(:order).permit(:order_status, :client_id, :order_type, :payment_status)
  end

end