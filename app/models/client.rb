class Client < ApplicationRecord
  belongs_to :client_type, optional: true
  
  has_many :orders, dependent: :restrict_with_exception

  validates :name, :client_type_id, presence: true
end