require 'tempfile'

class Storage::FTP < Storage::Base
  def initialize
    @host = ENV.fetch('FTP_HOST')
    @user = ENV.fetch('FTP_USER')
    @pass = ENV.fetch('FTP_PASS')
    @remote_path = ENV.fetch('FTP_PATH', '')
  end

  def store(id, data, options = {})
    tempfile = Tempfile.new(id)
    tempfile.binmode
    tempfile.write(data)
    tempfile.close

    Net::FTP.open(@host, @user, @pass) do |ftp|
      ftp.passive = true # Use passive mode, which is more firewall-friendly
      ftp.chdir(@remote_path) unless @remote_path.empty?
      ftp.putbinaryfile(tempfile.path, id)
    end
    true
  rescue Net::FTPError => e
    Rails.logger.error "FTP Storage Failed to Store: #{e.message}"
    false
  ensure
    # Ensure the tempfile is always removed from the local system.
    tempfile.unlink if tempfile
  end

  def retrieve(id, options = {})
    tempfile = Tempfile.new(id)
    tempfile.binmode
    tempfile.close

    Net::FTP.open(@host, @user, @pass) do |ftp|
      ftp.passive = true
      ftp.chdir(@remote_path) unless @remote_path.empty?
      # Download the remote file to our local tempfile.
      ftp.getbinaryfile(id, tempfile.path)
    end

    # Read the contents of the downloaded tempfile.
    File.read(tempfile.path, mode: 'rb')
  rescue Net::FTPError => e
    Rails.logger.error "FTP Storage Failed to Retrieve: #{e.message}"
    nil
  ensure
    # Ensure the tempfile is always removed.
    tempfile.unlink if tempfile
  end
end