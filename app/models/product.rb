
class Product < ApplicationRecord
  belongs_to :unit

  has_many :warehouse_stocks, dependent: :restrict_with_error
  has_many :warehouses, through: :warehouse_stocks
  has_many :stock_movements, dependent: :restrict_with_error

  attr_accessor :warehouse_id, :count, :create_movement

  validates :name, presence: true
  validates :article, presence: true, uniqueness: true

  def material?
    self.material == true
  end

  def create_product(article:, name:, unit_id:, warehouse_id:, count:, material: false, texture_main: nil, texture_internal: nil, texture_external: nil, create_movement: false)
    self.article = article
    self.name = name
    self.unit_id = unit_id
    self.material = material
    self.texture_main = texture_main
    self.texture_internal = texture_internal
    self.texture_external = texture_external

    self.warehouse_id = warehouse_id
    self.count = count
    self.create_movement = create_movement

    unless count.present? && count.to_s.match?(/\A\d+(\.\d{1,3})?\z/)
      errors.add(:count, :invalid)
      return false
    end

    Product.transaction do
      save!

      self.warehouse_stocks.create!(warehouse_id: warehouse_id, quantity: count)

      if ActiveModel::Type::Boolean.new.cast(create_movement)
        self.stock_movements.create!(warehouse_id: warehouse_id, quantity: count, movement_type: "receipt") if count.to_d > 0
      end
    end

    true
  rescue ActiveRecord::RecordInvalid => e
    errors.add(:base, e.record.errors.full_messages.join(", ")) unless e.record == self
    false
  end
end
