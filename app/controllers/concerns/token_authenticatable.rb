module TokenAuthenticatable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_with_token!
  end

  private

  def authenticate_with_token!
    token = extract_token_from_header
    
    if token
      user = AuthToken.authenticate(token)
      if user
        @current_user = user
      else
        raise UnauthorizedError, 'Invalid or expired token'
      end
    else
      raise UnauthorizedError, 'Missing authorization header'
    end
  end

  def extract_token_from_header
    header = request.headers['Authorization']
    header&.split(' ')&.last if header&.starts_with?('Bearer ')
  end

  def current_user
    @current_user
  end
end
