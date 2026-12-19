class AddComplexityToOrders < ActiveRecord::Migration[8.0]
  def change
    add_column :orders, :complexity, :integer
  end
end