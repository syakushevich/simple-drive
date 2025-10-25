class BlobManager
  class Error < StandardError; end
  class IdConflictError < Error; end
  class StorageError < Error; end
  class InvalidBase64Error < Error; end

  # Creates a new blob and its metadata.
  #
  # @param id [String] The external unique identifier.
  # @param encoded_data [String] The Base64 encoded data.
  # @return [BlobMetadata] The persisted metadata record on success.
  # @raise [IdConflictError] if the ID already exists.
  # @raise [InvalidBase64Error] if the data cannot be decoded.
  # @raise [StorageError] if the backend fails to store the data.
  def self.create(id:, encoded_data:)
    raise IdConflictError, 'ID has already been taken' if ::BlobMetadata.exists?(external_id: id)

    begin
      decoded_data = Base64.strict_decode64(encoded_data)
    rescue ArgumentError
      raise InvalidBase64Error, 'Invalid Base64 data provided'
    end

    metadata = nil
    ActiveRecord::Base.transaction do
      storage_backend_name = STORAGE_SERVICE.class.name.demodulize.downcase

      metadata = ::BlobMetadata.new(
        external_id: id,
        size: decoded_data.bytesize,
        storage_backend: storage_backend_name
      )

      store_options = { metadata_record: metadata }

      unless STORAGE_SERVICE.store(id, decoded_data, store_options)
        raise StorageError, "Failed to store blob in #{storage_backend_name}"
      end

      metadata.save!
    end

    metadata
  end

  # Finds a blob's metadata and retrieves its data from storage.
  #
  # @param id [String] The external unique identifier.
  # @return [Hash] A hash containing the :metadata record and the decoded :data.
  # @raise [ActiveRecord::RecordNotFound] if the metadata is not found.
  # @raise [StorageError] if the backend fails to retrieve the data.
  def self.find(id:)
    metadata = ::BlobMetadata.find_by!(external_id: id, storage_backend: ENV.fetch('STORAGE_BACKEND'))

    retrieval_service = "Storage::#{metadata.storage_backend.camelize}".constantize.new
    retrieve_options = { metadata_record: metadata }
    blob_data = retrieval_service.retrieve(metadata.external_id, retrieve_options)

    raise StorageError, 'Blob data not found in storage backend' unless blob_data

    { metadata: metadata, data: blob_data }
  end
end