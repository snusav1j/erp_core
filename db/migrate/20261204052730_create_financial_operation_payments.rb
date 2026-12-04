class CreateFinancialOperationPayments < ActiveRecord::Migration[8.0]
  def change
    create_table :financial_operation_payments do |t|
      t.references :financial_operation, null: false, foreign_key: true
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.text :comment

      t.timestamps
    end
  end
end