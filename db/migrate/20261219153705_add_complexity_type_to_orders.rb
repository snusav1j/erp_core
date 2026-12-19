class AddComplexityTypeToOrders < ActiveRecord::Migration[8.0]
  def change
    add_column :orders, :complexity_type, :integer, default: 0, null: false
  end
end