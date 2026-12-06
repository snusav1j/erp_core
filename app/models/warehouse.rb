class Warehouse < ApplicationRecord
  has_many :warehouse_stocks, dependent: :restrict_with_error
  has_many :products, through: :warehouse_stocks

  has_many :stock_movements, dependent: :restrict_with_error
  has_many :incoming_stock_movements, class_name: "StockMovement", foreign_key: :destination_warehouse_id, dependent: :restrict_with_error

  validates :name, presence: true
end