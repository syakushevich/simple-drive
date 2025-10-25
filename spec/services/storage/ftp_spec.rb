require 'rails_helper'
require 'net/ftp'

RSpec.describe Storage::FTP do
  before do
    ENV['FTP_HOST'] = 'ftp.example.com'
    ENV['FTP_USER'] = 'user'
    ENV['FTP_PASS'] = 'pass'
    ENV['FTP_PATH'] = ''
  end

  after do
    %w[FTP_HOST FTP_USER FTP_PASS FTP_PATH].each { |k| ENV.delete(k) }
  end

  subject(:storage) { described_class.new }
  let(:id) { 'ftp-file.dat' }
  let(:data) { 'ftp data' }
  let(:ftp_client) { instance_double(Net::FTP) }
  let(:tempfile) { instance_double(Tempfile, path: '/tmp/file', binmode: true, write: true, close: true, unlink: true) }

  before do
    # Mock Tempfile and Net::FTP interactions
    allow(Tempfile).to receive(:new).with(id).and_return(tempfile)
    allow(Net::FTP).to receive(:open).and_yield(ftp_client)
    allow(ftp_client).to receive(:passive=)
    allow(ftp_client).to receive(:chdir)
  end

  describe '#store' do
    it 'uploads a tempfile via FTP and returns true on success' do
      expect(tempfile).to receive(:write).with(data)
      expect(ftp_client).to receive(:putbinaryfile).with(tempfile.path, id)
      expect(storage.store(id, data)).to be true
    end

    it 'unlinks the tempfile after storing' do
      allow(ftp_client).to receive(:putbinaryfile)
      expect(tempfile).to receive(:unlink)
      storage.store(id, data)
    end

    it 'returns false and logs on FTP error' do
      allow(ftp_client).to receive(:putbinaryfile).and_raise(Net::FTPError)
      expect(Rails.logger).to receive(:error).with(/FTP Storage Failed to Store/)
      expect(storage.store(id, data)).to be false
    end
  end

  describe '#retrieve' do
    it 'downloads a file via FTP and returns its content' do
      expect(ftp_client).to receive(:getbinaryfile).with(id, tempfile.path)
      allow(File).to receive(:read).with(tempfile.path, mode: 'rb').and_return(data)
      expect(storage.retrieve(id)).to eq(data)
    end

    it 'unlinks the tempfile after retrieving' do
      allow(ftp_client).to receive(:getbinaryfile)
      allow(File).to receive(:read).and_return(data)
      expect(tempfile).to receive(:unlink)
      storage.retrieve(id)
    end

    it 'returns nil and logs on FTP error' do
      allow(ftp_client).to receive(:getbinaryfile).and_raise(Net::FTPError)
      expect(Rails.logger).to receive(:error).with(/FTP Storage Failed to Retrieve/)
      expect(storage.retrieve(id)).to be_nil
    end
  end
end