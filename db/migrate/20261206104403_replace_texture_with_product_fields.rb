class ReplaceTextureWithProductFields < ActiveRecord::Migration[8.0]
  def change
    remove_reference :products, :texture, foreign_key: true

    drop_table :textures

    add_column :products, :texture_main, :string
    add_column :products, :texture_internal, :string
    add_column :products, :texture_external, :string
  end
end