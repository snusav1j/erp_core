class CreateTextures < ActiveRecord::Migration[8.0]
  def change
    create_table :textures do |t|
      t.string :main
      t.string :internal
      t.string :external

      t.timestamps
    end
  end
end
