class AddManagerIdToClientsAndOrders < ActiveRecord::Migration[8.0]
  def change
    add_reference :clients, :manager, foreign_key: { to_table: :users }
    add_reference :orders, :manager, foreign_key: { to_table: :users }
  end
end