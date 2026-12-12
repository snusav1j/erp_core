class AddMainToClientCards < ActiveRecord::Migration[8.0]
  def change
    add_column :client_cards, :main, :boolean, default: false
  end
end
