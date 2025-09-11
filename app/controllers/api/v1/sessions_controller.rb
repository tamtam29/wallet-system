module Api
  module V1
    class SessionsController < ApplicationController
      skip_before_action :authenticate_with_token!, only: [:create]
  
      def create
        user = User.find_by(email: params[:email])
        if user && user.authenticate(params[:password])
          # Generate new token (automatically revokes previous ones)
          auth_token = user.generate_auth_token(
            device_info: request.headers['User-Agent']
          )
          
          render json: { 
            token: auth_token.token,
            expires_at: auth_token.expires_at,
            user: {
              id: user.id,
              email: user.email,
              name: user.name
            }
          }
        else
          raise UnauthorizedError, 'Invalid credentials'
        end
      end

      def destroy
        token = extract_token_from_header
        if token
          auth_token = AuthToken.find_by(token: token)
          auth_token&.revoke!
        end
        
        head :no_content
      end
      
      private
      
      def extract_token_from_header
        header = request.headers['Authorization']
        header&.split(' ')&.last if header&.starts_with?('Bearer ')
      end
    end
  end
end