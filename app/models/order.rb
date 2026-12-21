class Order < ApplicationRecord
  belongs_to :production_area, optional: false
  belongs_to :client
  belongs_to :manager, class_name: 'User', foreign_key: :manager_id, optional: true
  
  has_one :financial_operation, as: :source, dependent: :restrict_with_error

  has_many :attachments, as: :source, dependent: :destroy
  has_many :complexity_allocations, class_name: "OrderComplexityAllocation", dependent: :delete_all
  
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
    cashless_purchase_and_sale: 1,
    cashless_contracting: 2,
    cash: 3
  }

  enum :payment_status, {
    unpaid: 0,
    partially_paid: 1,
    paid: 2
  }

  enum :complexity_type, {
    standart: 0,
    complex: 1
  }

  # validates :order_number, uniqueness: true
  validates :order_type, presence: true
  validates :client_id, presence: true
  validates :complexity, numericality: { greater_than: 0, less_than: 10_000_000_000 }, allow_nil: true
  validate :order_amount_not_less_than_paid_amount, if: :will_save_change_to_order_amount?

  before_validation :set_default_statuses, on: :create

  before_update :reset_schedule_on_area_change, if: :will_save_change_to_production_area_id?
  after_update :set_contract_signing_status
  after_update :advance_status_by_dates
  after_update :update_financial_operation_amount

  EDIT_TYPE_ORDER_NUMBER = 'order_number'
  EDIT_TYPE_ORDER_AMOUNT = 'order_amount'

  EDIT_TYPE_WORK_START_DATE = 'work_start_date'
  EDIT_TYPE_FINAL_DATE = 'final_date'

  COMPLEXITY_STATUSES = [:contract_signed, :in_work, :in_production]

  def self.matching_reference(query)
    pattern = "%#{sanitize_sql_like(query)}%"
    where("orders.order_number::text ILIKE :q OR orders.id::text ILIKE :q", q: pattern)
      .or(where(client_id: Client.matching_query(query).select(:id)))
  end

  def get_order_number
    self&.order_number || self.id
  end

  def calculate_estimated_date!
    OrderComplexityAllocation.update_order_estimated_date!(order: self)
  end

  def measurement_confirmed?
    self.measurement_confirmed == true
  end

  def calculation_confirmed?
    self.calculation_confirmed == true
  end

  def measurement_attached?
    self.attachments.exists?(document_type: Attachment::TYPE_MEASUREMENT)
  end

  def take_in_work!
    self.update(order_status: :in_work) if self.can_take_in_work?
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

  def can_download_contract?
    !self.preliminary_calculation? && !self.calculation? && !self.measurement?
  end

  def measurement_stage?
    self.calculation_confirmed? && self.measurement_confirmed?
  end

  def can_take_in_work?
    self.contract_signed? && self.estimated_date.present?
  end

  def can_set_estimated_date?
    COMPLEXITY_STATUSES.include?(order_status&.to_sym)
  end

  def can_set_work_start_date?
    self.in_work?
  end

  def can_set_final_date?
    self.in_production?
  end

  private

  def reset_schedule_on_area_change
    complexity_allocations.delete_all
    self.estimated_date = nil
  end

  def set_default_statuses
    self.order_status ||= :preliminary_calculation
    self.payment_status ||= :unpaid
  end

  def order_amount_not_less_than_paid_amount
    return unless self.financial_operation.present?

    paid_amount = self.financial_operation.paid_amount

    if self.order_amount.to_d < paid_amount
      errors.add(:order_amount, I18n.t('model_errors.order.below_paid', paid: paid_amount))
    end
  end

  def advance_status_by_dates
    if self.in_work? && self.saved_change_to_work_start_date? && self.work_start_date_before_last_save.nil? && self.work_start_date.present?
      self.update_column(:order_status, Order.order_statuses[:in_production])
    # elsif self.in_production? && self.saved_change_to_final_date? && self.final_date_before_last_save.nil? && self.final_date.present?
    #   self.update_column(:order_status, Order.order_statuses[:completed])
    end
  end

  def update_financial_operation_amount
    return unless self.saved_change_to_order_amount?
    return unless self.financial_operation.present?

    self.financial_operation.update!(amount: self.order_amount)
    self.financial_operation.update_order_status!
  end

  def set_contract_signing_status
    return unless self.measurement_stage?
    return unless self.order_number.present? && self.order_amount.to_d > 0
    return if self.financial_operation.present?

    self.create_financial_operation!
    self.update_column(:order_status, Order.order_statuses[:contract_signing])
  end
end
