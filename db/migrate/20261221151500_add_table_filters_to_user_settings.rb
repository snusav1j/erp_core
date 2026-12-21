class AddTableFiltersToUserSettings < ActiveRecord::Migration[8.0]
  def change
    add_column :user_settings, :table_filters, :jsonb, default: {}, null: false
  end
end
