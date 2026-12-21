class Client < ApplicationRecord  
  belongs_to :manager, class_name: 'User', foreign_key: :manager_id, optional: true
  
  has_many :orders, dependent: :restrict_with_exception
  has_many :client_cards, dependent: :destroy

  validates :name, presence: true

  def self.matching_query(query)
    pattern = "%#{sanitize_sql_like(query)}%"
    matching_cards = ClientCard.where(main: true).reorder(nil).matching_details(query)
    where("clients.name ILIKE ?", pattern).or(where(id: matching_cards.select(:client_id)))
  end

  def main_client_card
    self.client_cards.find_by(main: true)
  end
  
end