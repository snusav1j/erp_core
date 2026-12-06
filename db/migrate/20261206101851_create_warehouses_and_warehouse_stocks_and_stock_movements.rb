
class CreateWarehousesAndWarehouseStocksAndStockMovements < ActiveRecord::Migration[8.0]
  def change
    remove_column :products, :quantity, :integer

    create_table :warehouses do |t|
      t.string :name, null: false
      t.string :address

      t.timestamps
    end

    create_table :warehouse_stocks do |t|
      t.references :warehouse, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.decimal :quantity, precision: 15, scale: 3, null: false, default: 0

      t.timestamps
    end

    add_index :warehouse_stocks, [:warehouse_id, :product_id], unique: true

    create_table :stock_movements do |t|
      t.references :warehouse, null: false, foreign_key: true
      t.references :destination_warehouse, foreign_key: { to_table: :warehouses }
      t.references :product, null: false, foreign_key: true
      t.decimal :quantity, precision: 15, scale: 3, null: false
      t.string :movement_type, null: false
      t.text :note

      t.timestamps
    end
  end
end
