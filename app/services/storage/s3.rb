require 'openssl'
require 'faraday'
require 'time'

class Storage::S3 < Storage::Base
  def initialize
    @aws_access_key_id = ENV.fetch('AWS_ACCESS_KEY_ID')
    @aws_secret_access_key = ENV.fetch('AWS_SECRET_ACCESS_KEY')
    @aws_region = ENV.fetch('AWS_REGION')
    @aws_bucket = ENV.fetch('AWS_BUCKET')
    @service = 's3'
    @host = "#{@aws_bucket}.s3.#{@aws_region}.amazonaws.com"
    @endpoint = "https://#{@host}"
  end

  def store(id, data, options = {})
    key = id # For S3, the `id` is the object `key`.
    http_method = 'PUT'
    uri = URI("#{@endpoint}/#{key}")

    headers, signature = prepare_request_headers(http_method: http_method, uri: uri, payload: data)
    headers['Authorization'] = signature

    response = Faraday.put(uri, data, headers)
    response.success?
  rescue => e
    Rails.logger.error "S3 Storage Failed to Store: #{e.message}"
    false
  end

  def retrieve(id, options = {})
    key = id
    http_method = 'GET'
    uri = URI("#{@endpoint}/#{key}")

    headers, signature = prepare_request_headers(http_method: http_method, uri: uri, payload: '')
    headers['Authorization'] = signature

    response = Faraday.get(uri, nil, headers)
    response.success? ? response.body : nil
  rescue => e
    Rails.logger.error "S3 Storage Failed to Retrieve: #{e.message}"
    nil
  end

  private

  # This is the core logic for creating an AWS v4 signature.
  def prepare_request_headers(http_method:, uri:, payload:)
    amz_date = Time.now.utc.strftime('%Y%m%dT%H%M%SZ')
    datestamp = Time.now.utc.strftime('%Y%m%d')
    payload_hash = Digest::SHA256.hexdigest(payload)

    headers = {
      'host' => @host,
      'x-amz-content-sha256' => payload_hash,
      'x-amz-date' => amz_date
    }

    # 1. Create the Canonical Request
    canonical_uri = uri.path
    canonical_querystring = uri.query || ''
    canonical_headers = headers.sort.map { |k, v| "#{k}:#{v}\n" }.join
    signed_headers = headers.sort.map { |k, v| k }.join(';')
    canonical_request = [
      http_method,
      canonical_uri,
      canonical_querystring,
      canonical_headers,
      signed_headers,
      payload_hash
    ].join("\n")

    # 2. Create the String to Sign
    algorithm = 'AWS4-HMAC-SHA256'
    credential_scope = [datestamp, @aws_region, @service, 'aws4_request'].join('/')
    string_to_sign = [
      algorithm,
      amz_date,
      credential_scope,
      Digest::SHA256.hexdigest(canonical_request)
    ].join("\n")

    # 3. Calculate the Signature
    signing_key = get_signature_key(@aws_secret_access_key, datestamp, @aws_region, @service)
    signature = OpenSSL::HMAC.hexdigest('sha256', signing_key, string_to_sign)

    # 4. Construct the Authorization Header
    auth_header = "#{algorithm} Credential=#{@aws_access_key_id}/#{credential_scope}, SignedHeaders=#{signed_headers}, Signature=#{signature}"

    [headers, auth_header]
  end

  def get_signature_key(key, date_stamp, region_name, service_name)
    k_date = OpenSSL::HMAC.digest('sha256', "AWS4" + key, date_stamp)
    k_region = OpenSSL::HMAC.digest('sha256', k_date, region_name)
    k_service = OpenSSL::HMAC.digest('sha256', k_region, service_name)
    k_signing = OpenSSL::HMAC.digest('sha256', k_service, 'aws4_request')
    k_signing
  end
end