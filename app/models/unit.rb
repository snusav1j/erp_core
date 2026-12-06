class Unit < ApplicationRecord
  has_many :products, dependent: :restrict_with_error

  validates :short_name, presence: true, uniqueness: true
end