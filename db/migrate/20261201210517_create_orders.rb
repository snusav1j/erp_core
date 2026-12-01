class CreateOrders < ActiveRecord::Migration[8.0]
  def change
    create_table :orders do |t|
      t.integer :order_status, null: false
      t.references :client, null: false, foreign_key: true
      t.integer :order_type, null: false
      t.integer :payment_status

      t.timestamps
    end
  end
end