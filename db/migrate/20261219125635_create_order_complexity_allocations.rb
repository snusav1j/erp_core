class CreateOrderComplexityAllocations < ActiveRecord::Migration[8.0]
  def change
    create_table :order_complexity_allocations do |t|
      t.references :order, null: false, foreign_key: true
      t.date :allocation_date, null: false
      t.integer :complexity, null: false

      t.timestamps
    end

    add_index :order_complexity_allocations, [:order_id, :allocation_date], unique: true, name: "index_order_complexity_allocations_on_order_and_date"
    add_index :order_complexity_allocations, :allocation_date
  end
end