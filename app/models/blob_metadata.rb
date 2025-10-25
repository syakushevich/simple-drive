class BlobMetadata < ApplicationRecord
  validates :external_id, presence: true, uniqueness: true
  validates :size, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :storage_backend, presence: true,
                              inclusion: { in: %w[local database s3 ftp],
                                           message: "%{value} is not a valid storage backend" }

  has_one :database_blob, dependent: :destroy
end