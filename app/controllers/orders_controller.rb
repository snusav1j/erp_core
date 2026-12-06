class OrdersController < ApplicationController

  def index
    @orders = Order.all.order(created_at: :desc)
  end

  def show
    @order = Order.find(params[:id])
  end

  def new_modal
    @order = Order.new(client_id: params[:client_id])
    respond_to :js
  end

  def edit_modal
    @edit_type = params[:edit_type]
    @order = Order.find(params[:id])
    respond_to :js
  end

  def create
    @order = Order.new(order_params)
    @created = save_with_toastr(@order)

    @orders = Order.all if @created
    respond_to :js
  end

  def in_work
    @order = Order.find(params[:id])
    
    @in_work = @order.take_in_work!
  end

  def confirm_measurement
    @order = Order.find(params[:id])
    
    @measurement_already_confirmed = @order.measurement_confirmed?
    @measurement_confirmed = @order.confirm_measurement!
    respond_to :js
  end
  
  def confirm_calculation
    @order = Order.find(params[:id])

    @calculation_already_confirmed = @order.calculation_confirmed?
    @calculation_confirmed = @order.confirm_calculation!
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
    params.require(:order).permit(:order_status, :client_id, :order_type, :payment_status, :order_number, :order_amount, :estimated_date, :work_start_date, :final_date)
  end

end