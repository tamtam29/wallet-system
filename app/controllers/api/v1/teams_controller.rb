module Api
  module V1
    class TeamsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_team, only: [:show, :update, :destroy]

      def index
        page = params[:page]&.to_i || 1
        per_page = params[:per_page]&.to_i || 10
        per_page = [per_page, 100].min # Cap at 100 per page
        
        teams = current_user.teams.page(page).per(per_page)
        
        render json: {
          data: teams,
          meta: {
            current_page: teams.current_page,
            per_page: teams.limit_value,
            total_pages: teams.total_pages,
            total_count: teams.total_count,
            next_page: teams.next_page,
            prev_page: teams.prev_page
          }
        }
      end

      def show
        render json: @team
      end

      def create
        team = current_user.teams.new(team_params)
        team.save!
        render json: team, status: :created
      end

      def update
        @team.update!(team_params)
        render json: @team
      end

      def destroy
        @team.destroy!
        head :no_content
      end

      private

      def set_team
        @team = current_user.teams.find(params[:id])
      end

      def team_params
        params.require(:team).permit(:name)
      end
    end
  end
end
