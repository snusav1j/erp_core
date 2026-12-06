class Order < ApplicationRecord
  belongs_to :client

  has_many :attachments, as: :source, dependent: :destroy
  has_one :financial_operation, as: :source, dependent: :restrict_with_error

  enum :order_status, {
    preliminary_calculation: 0,
    calculation: 1,
    measurement: 2,
    contract_signing: 3,
    contract_signed: 4,
    in_work: 5,
    in_production: 6,
    completed: 7,
    archived: 8
  }

  enum :order_type, {
    cashless: 0,
    cash: 1
  }

  enum :payment_status, {
    unpaid: 0,
    partially_paid: 1,
    paid: 2
  }

  validates :order_number, uniqueness: true
  
  before_validation :set_default_statuses, on: :create
  after_update :set_contract_signing_status

  EDIT_TYPE_ORDER_NUMBER = 'order_number'

  def measurement_confirmed?
    self.measurement_confirmed == true
  end

  def calculation_confirmed?
    self.calculation_confirmed == true
  end

  def measurement_attached?
    self.attachments.exists?(document_type: Attachment::TYPE_MEASUREMENT)
  end

  def confirm_measurement!
    return false unless !self.measurement_confirmed?

    self.update(measurement_confirmed: true, order_status: :measurement)
  end

  def confirm_calculation!
    return false unless !self.calculation_confirmed?

    self.update(calculation_confirmed: true, order_status: :calculation)
  end

  def create_financial_operation!
    FinancialOperation.create_financial_operation!(order: self)
  end

  def paid_class
    if self.unpaid?
      'color-badge-danger color-badge'
    elsif self.partially_paid?
      'color-badge-warning color-badge'
    elsif self.paid?
      'color-badge-success color-badge'
    else
      ''
    end
  end

  private

  def set_default_statuses
    self.order_status ||= :preliminary_calculation
    self.payment_status ||= :unpaid
  end

  def set_contract_signing_status
    return unless self.calculation_confirmed? && self.measurement_confirmed?
    return unless self.order_number.present? && self.order_amount.to_d > 0
    return if self.financial_operation.present?

    self.create_financial_operation!
    self.update_column(:order_status, Order.order_statuses[:contract_signing])
  end
end