
class FinancialOperation < ApplicationRecord
  belongs_to :source, polymorphic: true
  has_many :financial_operation_payments, dependent: :destroy

  def prepayment
    return if self.fully_paid?

    financial_operation_payment = self.financial_operation_payments.order(:created_at, :id).first
    return unless financial_operation_payment

    financial_operation_payment
  end

  def order?
    self.source_type == 'Order'
  end

  def paid_amount
    self.financial_operation_payments.sum(:amount)
  end

  def fully_paid?
    self.remaining_amount == 0
  end

  def remaining_amount
    self.amount - self.paid_amount
  end

  def update_order_status!
    return unless self.source.is_a?(Order)

    if self.paid_amount == 0
      self.source.update(payment_status: :unpaid)
    elsif self.fully_paid?
      self.source.update(payment_status: :paid)
    else
      self.source.update(payment_status: :partially_paid)
    end

    if self.financial_operation_payments.count == 1
      self.source.update(order_status: :contract_signed, contract_signed_date: Time.current)
    end
  end

  def source_type_name
    I18n.t("activerecord.attributes.financial_operation.source_types.#{self.source_type.downcase}")
  end

  def self.create_financial_operation!(order:)
    self.create!(
      amount: order.order_amount,
      source: order
    )
  end
end
