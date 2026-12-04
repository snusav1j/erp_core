class CreateClientCards < ActiveRecord::Migration[8.0]
  def change
    remove_column :clients, :client_type_id, :bigint
    remove_column :clients, :first_name, :string
    remove_column :clients, :last_name, :string
    remove_column :clients, :middle_name, :string
    remove_column :clients, :address, :string
    remove_column :clients, :phone, :string

    create_table :client_cards do |t|
      t.references :client, null: false, foreign_key: true
      t.bigint :client_type_id
      t.string :first_name
      t.string :last_name
      t.string :middle_name
      t.string :address
      t.string :phone

      t.timestamps
    end

    add_index :client_cards, :client_type_id
  end
end