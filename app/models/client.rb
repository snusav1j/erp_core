class Client < ApplicationRecord  
  belongs_to :manager, class_name: 'User', foreign_key: :manager_id, optional: true
  
  has_many :orders, dependent: :restrict_with_exception
  has_many :client_cards, dependent: :destroy

  validates :name, presence: true

  def main_client_card
    self.client_cards.find_by(main: true)
  end
  
end