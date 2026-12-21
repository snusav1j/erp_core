class OrderComplexityAllocation < ApplicationRecord
  belongs_to :order

  validates :allocation_date, presence: true, uniqueness: { scope: :order_id }
  validates :complexity, numericality: { greater_than: 0 }

  def self.get_grouped
    includes(order: [:client, :production_area]).order(:allocation_date, :id).group_by(&:allocation_date)
  end

  def self.other_bookings(order)
    order.production_area.complexity_allocations.where.not(order_id: order.id)
  end

  def self.daily_load(order, from: Date.current)
    other_bookings(order).where(allocation_date: from..).group(:allocation_date).sum(:complexity)
  end

  class SchedulingError < StandardError; end

  def self.plan(order, start_date: nil, load: nil)
    raise SchedulingError, I18n.t('model_errors.schedule.ineligible') unless order.can_set_estimated_date?
    raise SchedulingError, I18n.t('model_errors.schedule.missing_complexity') unless order.complexity&.positive?
    raise SchedulingError, I18n.t('model_errors.schedule.manual_only') if !start_date && order.complex?

    date = start_date || Date.current.next_weekday
    raise SchedulingError, I18n.t('model_errors.schedule.past') if date < Date.current

    capacity = order.production_area.daily_capacity
    load ||= daily_load(order, from: date)
    if start_date && load.fetch(date, 0) >= capacity
      raise SchedulingError, I18n.t('model_errors.schedule.full')
    end

    remaining = order.complexity
    portions = {}
    while remaining.positive?
      amount = [remaining, capacity - load.fetch(date, 0)].min
      if amount.positive?
        portions[date] = amount
        remaining -= amount
      end
      # Only a manual start can be Saturday. Its Sunday is available too.
      date = date.saturday? ? date.next_day : date.next_weekday
    end
    portions
  end

  def self.signature(order, portions)
    Digest::SHA256.hexdigest([order.production_area_id, order.production_area.daily_capacity, portions].to_json)
  end

  def self.update_order_estimated_date!(order:, new_date: nil, expected: nil)
    order.with_lock do
      order.production_area.lock!
      portions = plan(order, start_date: new_date)
      if expected && expected != signature(order, portions)
        raise SchedulingError, I18n.t('model_errors.schedule.stale')
      end

      order.complexity_allocations.delete_all
      portions.each do |date, amount|
        order.complexity_allocations.create!(allocation_date: date, complexity: amount)
      end
      order.update!(estimated_date: portions.keys.last)
    end
    true
  rescue SchedulingError => e
    order.errors.add(:base, e.message)
    false
  end
end
