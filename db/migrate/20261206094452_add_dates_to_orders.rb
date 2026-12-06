class AddDatesToOrders < ActiveRecord::Migration[8.0]
  def change
    add_column :orders, :estimated_date, :date
    add_column :orders, :work_start_date, :date
    add_column :orders, :final_date, :date
  end
end