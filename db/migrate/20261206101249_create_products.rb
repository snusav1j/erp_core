class CreateProducts < ActiveRecord::Migration[8.0]
  def change
    create_table :products do |t|
      t.string :article
      t.string :name
      t.integer :quantity
      t.references :unit, null: false, foreign_key: true
      t.references :texture, null: false, foreign_key: true
      t.boolean :material

      t.timestamps
    end
  end
end
