require 'rails_helper'

RSpec.describe "V1::BlobsController", type: :request do
  # Valid API token
  let!(:api_token) { ApiToken.create!(token: SecureRandom.hex, description: 'test token') }
  let(:auth_headers) { { 'Authorization' => "Bearer #{api_token.token}" } }
  let(:json_headers) { auth_headers.merge({ 'Content-Type' => 'application/json' }) }

  let(:blob_id) { 'test-file-123' }
  let(:decoded_data) { 'Hello Integration Test!' }
  let(:encoded_data) { Base64.strict_encode64(decoded_data) }

  def json_response
    JSON.parse(response.body)
  end

  describe 'POST /v1/blobs' do
    let(:valid_params) do
      { blob: { id: blob_id, data: encoded_data } }.to_json
    end

    context 'with valid authentication and parameters' do
      it 'calls BlobManager.create and returns a 201 Created status' do
        # We expect the controller to call our service with the correct params.
        # We return a mock metadata object.
        metadata_double = instance_double(BlobMetadata, external_id: blob_id)
        expect(BlobManager).to receive(:create)
          .with(id: blob_id, encoded_data: encoded_data)
          .and_return(metadata_double)

        post v1_blobs_path, params: valid_params, headers: json_headers

        expect(response).to have_http_status(:created)
        expect(json_response['id']).to eq(blob_id)
        expect(json_response['status']).to eq('created')
      end
    end

    context 'when the ID already exists' do
      it 'returns a 409 Conflict status' do
        # Simulate the service raising an IdConflictError
        allow(BlobManager).to receive(:create).and_raise(BlobManager::IdConflictError, 'ID has already been taken')

        post v1_blobs_path, params: valid_params, headers: json_headers

        expect(response).to have_http_status(:conflict)
        expect(json_response['error']).to eq('ID has already been taken')
      end
    end

    context 'with invalid Base64 data' do
      it 'returns a 400 Bad Request status' do
        allow(BlobManager).to receive(:create).and_raise(BlobManager::InvalidBase64Error, 'Invalid Base64 data provided')
        invalid_params = { blob: { id: blob_id, data: 'not-base64!' } }.to_json

        post v1_blobs_path, params: invalid_params, headers: json_headers

        expect(response).to have_http_status(:bad_request)
        expect(json_response['error']).to eq('Invalid Base64 data provided')
      end
    end

    context 'when storage fails' do
      it 'returns a 500 Internal Server Error' do
        allow(BlobManager).to receive(:create).and_raise(BlobManager::StorageError, 'Backend failed')

        post v1_blobs_path, params: valid_params, headers: json_headers

        expect(response).to have_http_status(:internal_server_error)
        expect(json_response['error']).to eq('Failed to process blob data')
      end
    end

    context 'without authentication' do
      it 'returns a 401 Unauthorized status' do
        post v1_blobs_path, params: valid_params, headers: { 'Content-Type' => 'application/json' }
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /v1/blobs/:id' do
    let(:timestamp) { Time.now.utc }
    let(:metadata) do
      instance_double(
        BlobMetadata,
        external_id: blob_id,
        size: decoded_data.bytesize,
        created_at: timestamp
      )
    end

    context 'when the blob exists' do
      it 'calls BlobManager.find and returns the blob data' do
        # Simulate the service finding the blob successfully
        expect(BlobManager).to receive(:find).with(id: blob_id).and_return({ metadata: metadata, data: decoded_data })

        get v1_blob_path(blob_id), headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(json_response['id']).to eq(blob_id)
        expect(json_response['data']).to eq(encoded_data)
        expect(json_response['size']).to eq(decoded_data.bytesize)
        expect(Time.parse(json_response['created_at'])).to be_within(1.second).of(timestamp)
      end
    end

    context 'when the blob does not exist' do
      it 'returns a 404 Not Found status' do
        # Simulate the service raising a not found error
        allow(BlobManager).to receive(:find).and_raise(ActiveRecord::RecordNotFound)

        get v1_blob_path('non-existent-id'), headers: auth_headers

        expect(response).to have_http_status(:not_found)
        expect(json_response['error']).to eq('Blob not found')
      end
    end

    context 'without authentication' do
      it 'returns a 401 Unauthorized status' do
        get v1_blob_path(blob_id) # No headers
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end