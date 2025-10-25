require Rails.root.join('app', 'services', 'storage', 'base')
require Rails.root.join('app', 'services', 'storage', 'local')
require Rails.root.join('app', 'services', 'storage', 'database')
require Rails.root.join('app', 'services', 'storage', 's3')
require Rails.root.join('app', 'services', 'storage', 'ftp')

backend_name = ENV.fetch('STORAGE_BACKEND', 'database')

STORAGE_SERVICE = case backend_name.downcase
                  when 'local'
                    Storage::Local.new
                  when 'database'
                    Storage::Database.new
                  when 's3'
                    Storage::S3.new
                  when 'ftp'
                    Storage::FTP.new
                  else
                    raise "Invalid STORAGE_BACKEND specified: #{backend_name}"
                  end

Rails.logger.info "SimpleDrive is configured with the '#{backend_name}' storage backend."