class Texture < ApplicationRecord
  has_many :products, dependent: :restrict_with_error

  validates :main, presence: true
end