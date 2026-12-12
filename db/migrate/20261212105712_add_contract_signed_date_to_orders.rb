class AddContractSignedDateToOrders < ActiveRecord::Migration[8.0]
  def change
    add_column :orders, :contract_signed_date, :datetime
  end
end
