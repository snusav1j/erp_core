class CreateAttachments < ActiveRecord::Migration[8.0]
  def change
    create_table :attachments do |t|
      t.string :source_type, null: false
      t.bigint :source_id, null: false
      t.string :name, null: false
      t.text :comment

      t.timestamps
    end

    add_index :attachments, [:source_type, :source_id], name: "index_attachments_on_source"
  end
end