class Attachment < ApplicationRecord
  belongs_to :source, polymorphic: true

  has_one_attached :file, dependent: :purge_later

  validates :file, presence: true
  validates :name, presence: true
  validate :only_one_measurement_per_source

  TYPE_ALL = 'all'
  TYPE_CALCULATION = 'calculation'
  TYPE_MEASUREMENT = 'measurement'

  def self.all_attachments
    self.where(document_type: Attachment::TYPE_ALL)
  end

  def type_measurement?
    self.document_type == TYPE_MEASUREMENT
  end

  def type_calculation?
    self.document_type == TYPE_CALCULATION
  end

  def has_file?
    self.file.attached?
  end

  def attach_file(file)
    self.file.attach(file)
  end

  def remove_file
    self.file.purge if self.has_file?
  end

  def full_file_name
    "#{self.name}.#{self.file.filename.extension}"
  end

  private

  def only_one_measurement_per_source
    return unless self.document_type == TYPE_MEASUREMENT
    return unless self.source

    if self.source.attachments.where(document_type: TYPE_MEASUREMENT).where.not(id: self.id).exists?
      self.errors.add(:base, I18n.t('model_errors.attachment.duplicate_measurement'))
    end
  end

end