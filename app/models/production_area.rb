class ProductionArea < ApplicationRecord
  has_many :orders, dependent: :restrict_with_error
  has_many :complexity_allocations, through: :orders

  validates :name, presence: true, uniqueness: true
  validates :max_daily_load, numericality: { greater_than: 0, less_than: 10_000_000_000 }
  validates :reserved_percent, numericality: { only_integer: true, in: 0..99 }
  validate :check_capacity, if: -> { max_daily_load_changed? || reserved_percent_changed? }

  def daily_capacity
    (max_daily_load * (100 - reserved_percent) / 100).floor(2)
  end

  private

  def check_capacity
    return if errors.any?

    if daily_capacity.zero?
      errors.add(:base, I18n.t('model_errors.production_area.zero_capacity'))
    elsif persisted?
      # Serialize limit changes with bookings for this area.
      ProductionArea.lock.find(id)
      peak = complexity_allocations.where(allocation_date: Date.current..)
                                   .group(:allocation_date).sum(:complexity).values.max || 0
      if peak > daily_capacity
        errors.add(:base, I18n.t('model_errors.production_area.below_peak', peak: peak.to_s('F')))
      end
    end
  end
end
