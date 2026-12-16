class AddDirectorFullNameAndInnAndKppFieldsToClientCards < ActiveRecord::Migration[8.0]
  def change
    add_column :client_cards, :inn, :string
    add_column :client_cards, :kpp, :string
    add_column :client_cards, :bik, :string
    add_column :client_cards, :checking_account, :string
    add_column :client_cards, :correspondent_account, :string
    add_column :client_cards, :city, :string

    add_column :client_cards, :director_first_name, :string
    add_column :client_cards, :director_last_name, :string
    add_column :client_cards, :director_middle_name, :string
  end
end