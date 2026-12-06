class StockMovement < ApplicationRecord

  MOVEMENT_TYPES = %w[receipt issue transfer adjustment].freeze

  belongs_to :warehouse
  belongs_to :destination_warehouse, class_name: "Warehouse", optional: true
  belongs_to :product

  validates :quantity, numericality: { greater_than: 0 }
  validates :movement_type, inclusion: { in: MOVEMENT_TYPES }

  validates :destination_warehouse, presence: true, if: -> { movement_type == "transfer" }
  validates :destination_warehouse, absence: true, unless: -> { movement_type == "transfer" }

  validate :destination_warehouse_must_be_different

  private

  def destination_warehouse_must_be_different
    if movement_type == "transfer" && warehouse_id == destination_warehouse_id
      errors.add(:destination_warehouse_id, :invalid)
    end
  end

end
