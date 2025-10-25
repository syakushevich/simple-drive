require 'rails_helper'

RSpec.describe BlobManager, type: :service do
  let(:id) { 'test-uuid-123' }
  let(:decoded_data) { 'Hello World' }
  let(:encoded_data) { Base64.strict_encode64(decoded_data) }
  let(:storage_service) { double("Storage::Local") }

  # Stub the global STORAGE_SERVICE constant to isolate our tests
  before do
    stub_const("STORAGE_SERVICE", storage_service)
    allow(storage_service).to receive(:class).and_return(Storage::Local)
  end

  describe '.create' do
    context 'when creation is successful' do
      before do
        allow(::BlobMetadata).to receive(:exists?).with(external_id: id).and_return(false)
        allow(storage_service).to receive(:store).and_return(true)
      end

      it 'creates a new BlobMetadata record' do
        expect {
          described_class.create(id: id, encoded_data: encoded_data)
        }.to change(::BlobMetadata, :count).by(1)
      end

      it 'stores the blob in the storage backend' do
        expect(storage_service).to receive(:store).with(id, decoded_data, an_instance_of(Hash))
        described_class.create(id: id, encoded_data: encoded_data)
      end

      it 'returns the new metadata record' do
        metadata = described_class.create(id: id, encoded_data: encoded_data)
        expect(metadata).to be_an_instance_of(::BlobMetadata)
        expect(metadata.external_id).to eq(id)
        expect(metadata.size).to eq(decoded_data.bytesize)
        expect(metadata.storage_backend).to eq('local')
      end
    end

    context 'when the ID already exists' do
      it 'raises an IdConflictError' do
        allow(::BlobMetadata).to receive(:exists?).with(external_id: id).and_return(true)
        expect {
          described_class.create(id: id, encoded_data: encoded_data)
        }.to raise_error(BlobManager::IdConflictError, 'ID has already been taken')
      end
    end

    context 'when the Base64 data is invalid' do
      it 'raises an InvalidBase64Error' do
        expect {
          described_class.create(id: id, encoded_data: 'not-valid-base64!')
        }.to raise_error(BlobManager::InvalidBase64Error)
      end
    end

    context 'when the storage backend fails to store the file' do
      it 'raises a StorageError and does not create metadata' do
        allow(::BlobMetadata).to receive(:exists?).with(external_id: id).and_return(false)
        allow(storage_service).to receive(:store).and_return(false)

        expect {
          described_class.create(id: id, encoded_data: encoded_data)
        }.to raise_error(BlobManager::StorageError)

        expect { ::BlobMetadata.count }.not_to change(::BlobMetadata, :count)
      end
    end
  end

  describe '.find' do
    let(:metadata) do
      instance_double(
        ::BlobMetadata,
        external_id: id,
        storage_backend: 'local'
      )
    end
    let(:retrieval_service) { double("Storage::Local") }
    let(:active_backend) { 'local' }

    before do
      # We must stub the ENV to match the condition in the .find method
      stub_env('STORAGE_BACKEND', active_backend)

      allow(::BlobMetadata).to receive(:find_by!).with(
        external_id: id,
        storage_backend: active_backend
      ).and_return(metadata)

      allow(Storage::Local).to receive(:new).and_return(retrieval_service)
    end

    context 'when the blob is found in the active backend' do
      it 'retrieves the blob data' do
        expect(retrieval_service).to receive(:retrieve).with(id, an_instance_of(Hash)).and_return(decoded_data)
        described_class.find(id: id)
      end

      it 'returns a hash with metadata and data' do
        allow(retrieval_service).to receive(:retrieve).and_return(decoded_data)
        result = described_class.find(id: id)
        expect(result[:metadata]).to eq(metadata)
        expect(result[:data]).to eq(decoded_data)
      end
    end

    context 'when metadata is not found for the active backend' do
      it 'raises ActiveRecord::RecordNotFound' do
        allow(::BlobMetadata).to receive(:find_by!).with(
          external_id: id,
          storage_backend: active_backend
        ).and_raise(ActiveRecord::RecordNotFound)

        expect {
          described_class.find(id: id)
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end
end