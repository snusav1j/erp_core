
class OrderComplexityAllocation < ApplicationRecord
  belongs_to :order

  validates :allocation_date, presence: true
  validates :complexity, numericality: { only_integer: true, greater_than: 0 }
  validates :allocation_date, uniqueness: { scope: :order_id }

  def self.get_grouped
    self.includes(:order).order(:allocation_date, :id).group_by(&:allocation_date)
  end

  def self.allocate_order!(order:, start_date:, daily_load:)
    remaining_complexity = order.complexity.to_i
    allocation_date = start_date
    last_allocation_date = nil
    daily_capacity = Order.complexity_daily_capacity

    while remaining_complexity > 0
      available_complexity = daily_capacity - daily_load[allocation_date].to_i

      if available_complexity > 0
        allocated_complexity = [remaining_complexity, available_complexity].min

        self.create!(
          order: order,
          allocation_date: allocation_date,
          complexity: allocated_complexity
        )

        daily_load[allocation_date] = daily_load[allocation_date].to_i + allocated_complexity
        remaining_complexity -= allocated_complexity
        last_allocation_date = allocation_date
      end

      allocation_date += 1
    end

    last_allocation_date
  end

  def self.recalculate_complexity_schedule!
    Order.transaction do
      orders = Order.lock.order(:created_at, :id).to_a
      orders.select! { |order| Order::COMPLEXITY_STATUSES.include?(order.order_status.to_sym) }

      daily_capacity = Order.complexity_daily_capacity
      raise "Доступная дневная загрузка должна быть больше 0" if daily_capacity <= 0

      self.delete_all

      orders.each do |order|
        order.update!(estimated_date: nil)
      end

      daily_load = Hash.new(0)

      orders.each do |order|
        next if order.complexity.to_i <= 0

        last_allocation_date = self.allocate_order!(
          order: order,
          start_date: Date.current + 1,
          daily_load: daily_load
        )

        order.update!(estimated_date: last_allocation_date)
      end
    end

    true
  end

  def self.update_order_estimated_date!(order:, new_date:)
    requested_order = order
    success = false
    new_date = new_date.to_date

    Order.transaction do
      orders = Order.lock.order(:created_at, :id).to_a
      fixed_order = orders.find { |item| item.id == requested_order.id }

      unless fixed_order.present? && Order::COMPLEXITY_STATUSES.include?(fixed_order.order_status.to_sym) && fixed_order.complexity.to_i > 0
        requested_order.errors.add(:estimated_date, "Заказ не участвует в распределении сложности")
        raise ActiveRecord::Rollback
      end

      daily_capacity = Order.complexity_daily_capacity
      raise "Доступная дневная загрузка должна быть больше 0" if daily_capacity <= 0

      self.delete_all

      orders.select! { |item| Order::COMPLEXITY_STATUSES.include?(item.order_status.to_sym) }

      orders.each do |item|
        item.update!(estimated_date: nil)
      end

      daily_load = Hash.new(0)

      orders.reject { |item| item.id == fixed_order.id }.each do |item|
        next if item.complexity.to_i <= 0

        last_allocation_date = self.allocate_order!(
          order: item,
          start_date: Date.current + 1,
          daily_load: daily_load
        )

        item.update!(estimated_date: last_allocation_date)
      end

      if daily_capacity - daily_load[new_date].to_i <= 0
        requested_order.errors.add(:base, "На выбранную дату нет свободной загрузки")
        raise ActiveRecord::Rollback
      end

      last_allocation_date = self.allocate_order!(
        order: fixed_order,
        start_date: new_date,
        daily_load: daily_load
      )

      fixed_order.update!(estimated_date: last_allocation_date)

      success = true
    end

    success
  end
end
