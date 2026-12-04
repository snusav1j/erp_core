class AddDocumentTypeToAttachments < ActiveRecord::Migration[8.0]
  def change
    add_column :attachments, :document_type, :string
  end
end
