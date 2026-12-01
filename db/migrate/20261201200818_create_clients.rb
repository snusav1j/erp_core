class CreateClients < ActiveRecord::Migration[8.0]
  def change
    create_table :clients do |t|
      t.references :client_type, foreign_key: true
      t.string :name
      t.string :first_name
      t.string :last_name
      t.string :middle_name
      t.string :address
      t.string :phone

      t.timestamps
    end
  end
end