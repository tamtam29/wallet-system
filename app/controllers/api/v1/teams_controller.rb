module Api
  module V1
    class TeamsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_team, only: [:show, :update, :destroy]

      def index
        teams = current_user.teams
        render json: teams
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
