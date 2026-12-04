class ClientCard < ApplicationRecord
  validates :first_name, :client_type_id, presence: true
  belongs_to :client_type, optional: true
  belongs_to :client

  def full_name
    [self.last_name, self.first_name, self.middle_name].compact.join(' ')
  end

  def short_full_name
    short_first_name = self.first_name&.first&.upcase
    short_middle_name = self.middle_name&.first&.upcase

    full_name = [self.last_name]
    full_name << "#{short_first_name}." if short_first_name.present?
    full_name << "#{short_middle_name}." if short_middle_name.present?

    full_name.compact.join(' ')
  end
end