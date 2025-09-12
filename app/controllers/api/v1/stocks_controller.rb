module Api
  module V1
    class StocksController < ApplicationController
      before_action :authenticate_user!
      before_action :set_stock, only: [:show, :update, :destroy]

      def index
        page = params[:page]&.to_i || 1
        per_page = params[:per_page]&.to_i || 10
        per_page = [per_page, 100].min # Cap at 100 per page
        
        stocks = current_user.stocks.page(page).per(per_page)
        
        render json: {
          data: stocks,
          meta: {
            current_page: stocks.current_page,
            per_page: stocks.limit_value,
            total_pages: stocks.total_pages,
            total_count: stocks.total_count,
            next_page: stocks.next_page,
            prev_page: stocks.prev_page
          }
        }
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
