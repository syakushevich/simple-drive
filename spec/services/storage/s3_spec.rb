require 'rails_helper'

RSpec.describe Storage::S3 do
  before do
    ENV['AWS_ACCESS_KEY_ID'] = 'test_key'
    ENV['AWS_SECRET_ACCESS_KEY'] = 'test_secret'
    ENV['AWS_REGION'] = 'us-east-1'
    ENV['AWS_BUCKET'] = 'test-bucket'
  end

  after do
    ENV.delete('AWS_ACCESS_KEY_ID')
    ENV.delete('AWS_SECRET_ACCESS_KEY')
    ENV.delete('AWS_REGION')
    ENV.delete('AWS_BUCKET')
  end

  let(:storage) { described_class.new }
  let(:id) { 's3-object.bin' }
  let(:data) { 's3 data' }
  let(:success_response) { double('Faraday::Response', success?: true, body: data) }
  let(:failure_response) { double('Faraday::Response', success?: false) }

  describe '#store' do
    it 'makes a PUT request to Faraday and returns true on success' do
      expect(Faraday).to receive(:put).with(
        an_instance_of(URI::HTTPS),
        data,
        hash_including('Authorization')
      ).and_return(success_response)

      expect(storage.store(id, data)).to be true
    end

    it 'returns false if the Faraday request is not successful' do
      expect(Faraday).to receive(:put).and_return(failure_response)
      expect(storage.store(id, data)).to be false
    end
  end

  describe '#retrieve' do
    it 'makes a GET request and returns the response body on success' do
      expect(Faraday).to receive(:get).with(
        an_instance_of(URI::HTTPS),
        nil,
        hash_including('Authorization')
      ).and_return(success_response)

      expect(storage.retrieve(id)).to eq(data)
    end

    it 'returns nil if the Faraday request is not successful' do
      expect(Faraday).to receive(:get).and_return(failure_response)
      expect(storage.retrieve(id)).to be_nil
    end

    it 'returns nil and logs on network error' do
      expect(Faraday).to receive(:get).and_raise(Faraday::ConnectionFailed)
      expect(Rails.logger).to receive(:error).with(/S3 Storage Failed to Retrieve/)
      expect(storage.retrieve(id)).to be_nil
    end
  end
end