class ClientCard < ApplicationRecord
  validates :first_name, :client_type_id, presence: true
  belongs_to :client_type, optional: true
  belongs_to :client

  after_create :set_main_if_first
  after_destroy :set_main_if_last

  default_scope { order(main: :desc, last_name: :asc, first_name: :asc) }

  def self.matching_details(query)
    details = <<~SQL.squish
      concat_ws(' ', last_name, first_name, middle_name, phone, city, address,
                inn, kpp, bik, checking_account, correspondent_account,
                director_last_name, director_first_name, director_middle_name,
                client_types.name)
    SQL
    cards = left_joins(:client_type)
    matches = cards.where("#{details} ILIKE ?", "%#{sanitize_sql_like(query)}%")
    digits = query.gsub(/\D/, '')
    if digits.present? && query.match?(/\A[\d+()\s-]+\z/)
      matches = matches.or(cards.where("regexp_replace(phone, '[^0-9]', '', 'g') LIKE ?", "%#{digits}%"))
    end
    matches
  end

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

  def director_full_name
    [self.director_last_name, self.director_first_name, self.director_middle_name].compact.join(' ')
  end

  def director_short_full_name
    short_first_name = self.director_first_name&.first&.upcase
    short_middle_name = self.director_middle_name&.first&.upcase

    full_name = [self.director_last_name]
    full_name << "#{short_first_name}." if short_first_name.present?
    full_name << "#{short_middle_name}." if short_middle_name.present?

    full_name.compact.join(' ')
  end

  def set_main!
    return if self.main?

    self.client.client_cards.update_all(main: false)
    self.update(main: true)
  end

  def main?
    self.main == true
  end

  private

  def set_main_if_first
    self.update(main: true) if self.client.client_cards.count == 1
  end

  def set_main_if_last
    remaining_card = self.client.client_cards.first
    remaining_card&.update(main: true) if self.client.client_cards.count == 1
  end
end