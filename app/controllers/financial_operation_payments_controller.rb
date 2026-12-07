class FinancialOperationPaymentsController < ApplicationController
  def index
    @financial_operation_payments = FinancialOperationPayment.all
  end

  def show
    @financial_operation_payment = FinancialOperationPayment.find(params[:id])
  end

  def new_modal
    @financial_operation = FinancialOperation.find(params[:financial_operation_id])
    @financial_operation_payment = @financial_operation.financial_operation_payments.new(
      amount: @financial_operation.remaining_amount
    )

    respond_to :js
  end

  def edit_modal
    @financial_operation_payment = FinancialOperationPayment.find(params[:id])
    @financial_operation = @financial_operation_payment.financial_operation

    respond_to :js
  end

  def update
    @financial_operation_payment = FinancialOperationPayment.find(params[:id])
    @financial_operation = @financial_operation_payment.financial_operation

    @financial_operation_payment.update_payment!(
      amount: payment_params[:amount],
      comment: payment_params[:comment]
    )

    @updated = true
    @financial_operations = FinancialOperation.all

    respond_to :js
  rescue ActiveRecord::RecordInvalid => e
    @financial_operation_payment = e.record
    @financial_operation = @financial_operation_payment.financial_operation
    @updated = false
    flash.now[:danger] = { description: e.record.errors.full_messages.join(', ') }
    respond_to :js
  rescue StandardError => e
    @updated = false
    flash.now[:danger] = { description: e.message }
    respond_to :js
  end

  def create
    @financial_operation = FinancialOperation.find(payment_params[:financial_operation_id])

    @financial_operation_payment = FinancialOperationPayment.create_for_operation!(
      financial_operation: @financial_operation,
      amount: payment_params[:amount],
      comment: payment_params[:comment]
    )

    @created = true
    @financial_operations = FinancialOperation.all

    respond_to :js
  rescue ActiveRecord::RecordInvalid => e
    @financial_operation_payment = e.record
    @financial_operation = @financial_operation_payment.financial_operation
    @created = false
    flash.now[:danger] = { description: e.record.errors.full_messages.join(', ') }
    respond_to :js
  rescue StandardError => e
    @created = false
    flash.now[:danger] = { description: e.message }
    respond_to :js
  end

  def destroy
    @financial_operation_payment = FinancialOperationPayment.find(params[:id])
    @financial_operation = @financial_operation_payment.financial_operation

    @destroyed = FinancialOperationPayment.transaction do
      result = @financial_operation_payment.destroy
      @financial_operation.update_order_status! if result
      result
    end

    @financial_operations = FinancialOperation.all

    respond_to :js
  end

  private

  def payment_params
    params.require(:financial_operation_payment).permit(:financial_operation_id, :amount, :comment)
  end
end
