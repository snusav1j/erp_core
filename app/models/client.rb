class Client < ApplicationRecord  
  has_many :orders, dependent: :restrict_with_exception
  has_many :client_cards, dependent: :destroy

  validates :name, presence: true
end