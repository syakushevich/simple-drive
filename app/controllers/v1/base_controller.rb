class V1::BaseController < ActionController::API
  include ActionController::HttpAuthentication::Token::ControllerMethods

  before_action :authenticate

  private

  def authenticate
    authenticate_or_request_with_http_token do |token, _options|
      # Use secure_compare to prevent timing attacks
      ApiToken.find_each do |api_token|
        return true if ActiveSupport::SecurityUtils.secure_compare(api_token.token, token)
      end
      false
    end
  end
end