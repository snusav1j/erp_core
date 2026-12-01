class Order < ApplicationRecord
  belongs_to :client

  enum :order_status, {
    calculation: 0,
    archived: 1,
    in_progress: 2,
    ready: 3,
    shipped: 4,
    completed: 5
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

  after_initialize :set_default_payment_status, if: :new_record?

  private

  def set_default_payment_status
    self.payment_status ||= :unpaid
  end
end