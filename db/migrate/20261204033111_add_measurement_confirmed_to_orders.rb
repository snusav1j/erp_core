class AddMeasurementConfirmedToOrders < ActiveRecord::Migration[8.0]
  def change
    add_column :orders, :measurement_confirmed, :boolean, default: false, null: false
  end
end