class Order < ApplicationRecord
  belongs_to :client
  has_many :attachments, as: :source, dependent: :destroy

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

  before_validation :set_default_statuses, on: :create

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

  private

  def set_default_statuses
    self.order_status ||= :preliminary_calculation
    self.payment_status ||= :unpaid
  end
end