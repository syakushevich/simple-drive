class Storage::Local < Storage::Base
  def initialize
    @storage_path = 'storage'
    FileUtils.mkdir_p(@storage_path) unless Dir.exist?(@storage_path)
  end

  def store(id, data, options = {})
    file_path = full_path(id)
    # Write in binary mode
    File.open(file_path, 'wb') { |file| file.write(data) }
    true
  rescue => e
    Rails.logger.error "Local Storage Failed to Store: #{e.message}"
    false
  end

  def retrieve(id, options = {})
    file_path = full_path(id)
    return nil unless File.exist?(file_path)

    # Read in binary mode
    File.read(file_path, mode: 'rb')
  rescue => e
    Rails.logger.error "Local Storage Failed to Retrieve: #{e.message}"
    nil
  end

  private

  def full_path(id)
    File.join(@storage_path, id)
  end
end