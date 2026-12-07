class FinancialOperationPayment < ApplicationRecord
  belongs_to :financial_operation

  after_create :update_financial_operation_status

  validates :amount, numericality: { greater_than: 0 }

  def self.create_for_operation!(financial_operation:, amount:, comment: nil)
    amount = amount.to_d
    paid_amount = financial_operation.financial_operation_payments.sum(:amount)
    remaining_amount = financial_operation.amount - paid_amount

    payment = self.new(
      financial_operation: financial_operation,
      amount: amount,
      comment: comment
    )

    payment.errors.add(:base, I18n.t("model_errors.financial_operation_payment.amount_must_be_positive")) if amount <= 0
    payment.errors.add(:base, I18n.t("model_errors.financial_operation_payment.amount_exceeds_remaining")) if amount > remaining_amount

    raise ActiveRecord::RecordInvalid, payment if payment.errors.any?

    payment.save!
    payment
  end

  def update_payment!(amount:, comment:)
    operation = self.financial_operation

    if amount.blank?
      self.errors.add(:amount, :blank)
      raise ActiveRecord::RecordInvalid, self
    end

    amount = amount.to_d

    FinancialOperationPayment.transaction do
      if amount == 0
        self.destroy!
      else
        other_payments_amount = operation.financial_operation_payments.where.not(id: self.id).sum(:amount)
        remaining_amount = operation.amount - other_payments_amount

        if amount > remaining_amount
          self.errors.add(:amount, I18n.t("model_errors.financial_operation_payment.amount_exceeds_remaining"))
          raise ActiveRecord::RecordInvalid, self
        end

        self.amount = amount
        self.comment = comment
        self.save!
      end

      operation.update_order_status!
    end
  end

  private

  def update_financial_operation_status
    self.financial_operation.update_order_status!
  end
end