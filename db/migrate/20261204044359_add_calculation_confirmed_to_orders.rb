class AddCalculationConfirmedToOrders < ActiveRecord::Migration[8.0]
  def change
    add_column :orders, :calculation_confirmed, :boolean, default: false, null: false
  end
end
