class ClientType < ApplicationRecord
  has_many :clients, dependent: :restrict_with_exception

  validates :name, presence: true, uniqueness: true

end