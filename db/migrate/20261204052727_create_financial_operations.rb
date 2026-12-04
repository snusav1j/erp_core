class CreateFinancialOperations < ActiveRecord::Migration[8.0]
  def change
    create_table :financial_operations do |t|
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :source_type, null: false
      t.bigint :source_id, null: false

      t.timestamps
    end

    add_index :financial_operations, [:source_type, :source_id], name: "index_financial_operations_on_source"
  end
end