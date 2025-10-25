require 'rails_helper'

RSpec.describe Storage::Local do
  subject(:storage) { described_class.new }
  let(:id) { 'local-file.txt' }
  let(:data) { 'some binary data' }
  let(:storage_path) { 'storage' }
  let(:full_path) { File.join(storage_path, id) }

  describe '#store' do
    let(:file) { double('File') }

    before do
      # Mock the file system interactions
      allow(File).to receive(:open).with(full_path, 'wb').and_yield(file)
      allow(file).to receive(:write)
    end

    it 'writes the data to a file in binary mode' do
      expect(file).to receive(:write).with(data)
      storage.store(id, data)
    end

    it 'returns true on success' do
      expect(storage.store(id, data)).to be true
    end

    it 'returns false and logs on failure' do
      allow(File).to receive(:open).and_raise(IOError)
      expect(Rails.logger).to receive(:error).with(/Local Storage Failed to Store/)
      expect(storage.store(id, data)).to be false
    end
  end

  describe '#retrieve' do
    it 'returns the file content if it exists' do
      allow(File).to receive(:exist?).with(full_path).and_return(true)
      allow(File).to receive(:read).with(full_path, mode: 'rb').and_return(data)
      expect(storage.retrieve(id)).to eq(data)
    end

    it 'returns nil if the file does not exist' do
      allow(File).to receive(:exist?).with(full_path).and_return(false)
      expect(storage.retrieve(id)).to be_nil
    end

    it 'returns nil and logs on failure' do
      allow(File).to receive(:exist?).with(full_path).and_return(true)
      allow(File).to receive(:read).and_raise(IOError)
      expect(Rails.logger).to receive(:error).with(/Local Storage Failed to Retrieve/)
      expect(storage.retrieve(id)).to be_nil
    end
  end
end