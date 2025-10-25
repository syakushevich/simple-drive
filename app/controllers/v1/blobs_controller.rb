class V1::BlobsController < V1::BaseController
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from BlobManager::IdConflictError, with: :handle_conflict
  rescue_from BlobManager::InvalidBase64Error, with: :handle_bad_request
  rescue_from BlobManager::StorageError, with: :handle_storage_error

  # POST /v1/blobs
  def create
    blob_params = require_blob_params
    metadata = BlobManager.create(id: blob_params[:id], encoded_data: blob_params[:data])

    render json: { id: metadata.external_id, status: 'created' }, status: :created
  end

  # GET /v1/blobs/:id
  def show
    result = BlobManager.find(id: params[:id])

    render json: {
      id: result[:metadata].external_id,
      data: Base64.strict_encode64(result[:data]),
      size: result[:metadata].size,
      created_at: result[:metadata].created_at
    }, status: :ok
  end

  private

  def require_blob_params
    params.require(:blob).permit(:id, :data)
  end

  def record_not_found
    render_error('Blob not found', :not_found)
  end

  def handle_conflict(exception)
    render_error(exception.message, :conflict)
  end

  def handle_bad_request(exception)
    render_error(exception.message, :bad_request)
  end

  def handle_storage_error(exception)
    Rails.logger.error("Storage Error: #{exception.message}")
    render_error('Failed to process blob data', :internal_server_error)
  end

  def render_error(message, status)
    render json: { error: message }, status: status
  end
end