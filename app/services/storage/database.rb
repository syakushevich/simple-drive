class Storage::Database < Storage::Base
  # For the database backend, we need the metadata record to create the association.
  def store(id, data, options = {})
    metadata_record = options[:metadata_record]
    unless metadata_record
      raise ArgumentError, "Database storage requires a :metadata_record option"
    end

    # Create the associated blob record. The `!` will raise an exception on failure.
    DatabaseBlob.create!(blob_metadata: metadata_record, data: data)
    true
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error "Database Storage Failed to Store: #{e.message}"
    false
  end

  # The metadata record is the entry point to find the data.
  def retrieve(id, options = {})
    metadata_record = options[:metadata_record]
    unless metadata_record
      raise ArgumentError, "Database storage requires a :metadata_record option"
    end

    # The `&.` (safe navigation) operator prevents an error if database_blob is nil.
    metadata_record.database_blob&.data
  end
end