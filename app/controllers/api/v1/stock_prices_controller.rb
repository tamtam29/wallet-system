module Api
  module V1
    class StockPricesController < ApplicationController
      before_action :authenticate_user!

      # GET /api/v1/stock_prices/price?symbol=NIFTY
      def price
        symbol = params[:symbol]
        raise BadRequestError, 'Symbol parameter is required' unless symbol

        price_data = LatestStockPrice.price(symbol)
        render json: { symbol: symbol, data: price_data }
      end

      # GET /api/v1/stock_prices/prices?symbols=NIFTY,SENSEX
      def prices
        symbols = params[:symbols]
        raise BadRequestError, 'Symbols parameter is required' unless symbols

        symbols_array = symbols.split(',').map(&:strip)
        prices_data = LatestStockPrice.prices(symbols_array)
        render json: { symbols: symbols_array, data: prices_data }
      end

      # GET /api/v1/stock_prices/all
      def all
        all_prices = LatestStockPrice.price_all
        render json: { data: all_prices }
      end
    end
  end
end
