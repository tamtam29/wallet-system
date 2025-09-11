class ApplicationController < ActionController::API
  include TokenAuthenticatable
  include ApiResponseHandler

  def authenticate_user!
    raise UnauthorizedError, 'Authentication required' unless current_user
  end
end
