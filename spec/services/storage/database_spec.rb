require 'rails_helper'

RSpec.describe Storage::Database do
  subject(:storage) { described_class.new }
  let(:id) { 'db-blob-1' }
  let(:data) { 'database data' }
  let(:metadata) { instance_double(::BlobMetadata) }
  let(:options) { { metadata_record: metadata } }

  describe '#store' do
    it 'creates a DatabaseBlob associated with the metadata' do
      expect(::DatabaseBlob).to receive(:create!).with(blob_metadata: metadata, data: data)
      storage.store(id, data, options)
    end

    it 'returns true on success' do
      allow(::DatabaseBlob).to receive(:create!).and_return(true)
      expect(storage.store(id, data, options)).to be true
    end

    it 'raises ArgumentError if metadata_record is missing' do
      expect { storage.store(id, data) }.to raise_error(ArgumentError)
    end

    it 'returns false and logs on failure' do
      allow(::DatabaseBlob).to receive(:create!).and_raise(ActiveRecord::RecordInvalid)
      expect(Rails.logger).to receive(:error).with(/Database Storage Failed to Store/)
      expect(storage.store(id, data, options)).to be false
    end
  end

  describe '#retrieve' do
    let(:db_blob) { instance_double(::DatabaseBlob, data: data) }

    it 'returns the data from the associated database_blob' do
      allow(metadata).to receive(:database_blob).and_return(db_blob)
      expect(storage.retrieve(id, options)).to eq(data)
    end

    it 'returns nil if there is no associated database_blob' do
      allow(metadata).to receive(:database_blob).and_return(nil)
      expect(storage.retrieve(id, options)).to be_nil
    end

    it 'raises ArgumentError if metadata_record is missing' do
      expect { storage.retrieve(id) }.to raise_error(ArgumentError)
    end
  end
end