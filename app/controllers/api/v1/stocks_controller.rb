module Api
  module V1
    class StocksController < ApplicationController
      before_action :authenticate_user!
      before_action :set_stock, only: [:show, :update, :destroy]

      def index
        stocks = Stock.all
        render json: stocks
      end

      def show
        render json: @stock
      end

      def create
        stock = current_user.stocks.build(stock_params)
        stock.save!
        render json: stock, status: :created
      end

      def update
        @stock.update!(stock_params)
        render json: @stock
      end

      def destroy
        @stock.destroy!
        head :no_content
      end

      private

      def set_stock
        @stock = Stock.find(params[:id])
      end

      def stock_params
        params.require(:stock).permit(:name)
      end
    end
  end
end
