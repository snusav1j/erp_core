class ClientType < ApplicationRecord
  has_many :client_cards, dependent: :restrict_with_error
  has_many :clients, through: :client_cards

  validates :name, presence: true, uniqueness: true

end