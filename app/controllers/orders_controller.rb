class OrdersController < ApplicationController

  def index
    @orders = Order.all.order(created_at: :desc)
  end

  def show
    @order = Order.find(params[:id])
    setup_crud_breadcrumbs(@order)
  rescue StandardError => e
    flash.now[:alert] = e.message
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
    @order.manager_id = current_user.id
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

  def download_order_contract_modal
    @order = Order.find(params[:id])
    respond_to :js
  end

  def calculate_estimated_date
    @order = Order.find(params[:id])
    @calculated = @order.calculate_estimated_date! if !@order.complex?
  end

  def change_estimated_date
    @order = Order.find(params[:id])
    new_estimated_date = params[:order][:estimated_date]

    @updated = @order.update(estimated_date: new_estimated_date)

    if @updated
      OrderComplexityAllocation.recalculate_complexity_schedule!
      @order.reload
    else
      flash.now[:danger] = { description: @order.errors.full_messages.join(', ') }
    end

    respond_to :js
  rescue StandardError => e
    flash.now[:danger] = { description: e.message }
    @updated = false
    respond_to :js
  end

  def update_attribute
    @order = current_company.orders.find(params[:id])
    @attribute = params[:attribute]
    @value = params[:value]
    setup_crud_breadcrumbs(@order)

    allowed_attributes = %w[warehouse_id currency_id bank_account_id comment self_pickup vehicle_id]

    unless allowed_attributes.include?(@attribute)
      head :forbidden
      return
    end

    @updated = update_with_toastr(@order, { @attribute => @value })

    respond_to :js
  rescue StandardError => e
    flash.now[:alert] = e.message
    respond_to :js
  end

  def download_order_contract
    order = Order.find(params[:id])
    client_card_id = params.dig(:order_contract, :client_card_id) || params[:client_card_id]
    client_card = order.client.client_cards.find(client_card_id)

    contract_date = order.contract_signed_date.present? ? date_to_russian(order.contract_signed_date) : date_to_russian(order.created_at)

    tax_percent = 22
    contracting_percent = 70

    order_amount = order.order_amount || 0
    order_amount_tax = order_amount * tax_percent / 100
    order_amount_contracting = order_amount * contracting_percent / 100
    order_amount_contracting_tax = order_amount_contracting * tax_percent / 100

    order_prepayment_amount = order.financial_operation&.prepayment&.amount || 0
    order_prepayment_amount_tax = order_prepayment_amount * tax_percent / 100
    order_prepayment_amount_contracting = order_amount_contracting
    order_prepayment_amount_contracting_tax = order_prepayment_amount_contracting * tax_percent / 100

    context = {
      order: order,
      contract_date: contract_date,
      client_card: client_card,
      tax_percent: tax_percent,
      order_amount: amount_with_words(order_amount),
      order_amount_tax: amount_with_words(order_amount_tax),
      order_amount_contracting: amount_with_words(order_amount_contracting),
      order_prepayment_amount: amount_with_words(order_prepayment_amount),
      order_prepayment_amount_tax: amount_with_words(order_prepayment_amount_tax),
      order_prepayment_amount_contracting: amount_with_words(order_prepayment_amount_contracting),
      order_prepayment_amount_contracting_tax: amount_with_words(order_prepayment_amount_contracting_tax)
    }

    if order.cashless? || order.cash?
      template = Sablon.template(Rails.root.join("public/templates/order_contract.docx").to_s)
      document_name = "Договор_#{client_card.last_name}_#{order.order_number}.docx"

    elsif order.cashless_purchase_and_sale?
      template = Sablon.template(Rails.root.join("public/templates/order_contract_purchase_and_sale.docx").to_s)
      document_name = "Договор_#{client_card.last_name}_#{order.order_number}.docx"

    elsif order.cashless_contracting?
      template = Sablon.template(Rails.root.join("public/templates/order_contract_contracting.docx").to_s)
      document_name = "Договор_#{client_card.last_name}_#{order.order_number}.docx"
    end

    Tempfile.create(["Договор_#{order.id}_", ".docx"], Rails.root.join("tmp")) do |file|
      file.close

      template.render_to_file(file.path, context)

      send_data File.binread(file.path), filename: document_name, type: "application/vnd.openxmlformats-officedocument.wordprocessingml.document", disposition: "attachment"
    end
  end

  private

  def order_params
    params.require(:order).permit(:order_status, :client_id, :order_type, :payment_status, :order_number, :order_amount, :estimated_date, :work_start_date, :final_date, :complexity, :complexity_type)
  end

end