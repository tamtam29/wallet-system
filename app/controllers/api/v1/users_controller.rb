module Api
  module V1
    class UsersController < ApplicationController
      before_action :authenticate_user!
      before_action :set_user, only: [:show, :update, :destroy]

      def index
        page = params[:page]&.to_i || 1
        per_page = params[:per_page]&.to_i || 10
        per_page = [per_page, 100].min # Cap at 100 per page
        
        users = User.all.page(page).per(per_page)
        
        render json: {
          data: users,
          meta: {
            current_page: users.current_page,
            per_page: users.limit_value,
            total_pages: users.total_pages,
            total_count: users.total_count,
            next_page: users.next_page,
            prev_page: users.prev_page
          }
        }
      end

      def show
        render json: @user
      end

      def create
        user = User.new(user_params)
        user.save!
        render json: user, status: :created
      end

      def update
        @user.update!(user_params)
        render json: @user
      end

      def destroy
        @user.destroy!
        head :no_content
      end

      private

      def set_user
        @user = User.find(params[:id])
      end

      def user_params
        params.require(:user).permit(:email, :password, :name)
      end
    end
  end
end
