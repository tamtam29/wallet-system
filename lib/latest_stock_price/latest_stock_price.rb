require_relative 'version'
require_relative 'configuration'
require_relative 'client'
require_relative 'errors'

module LatestStockPrice
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def price(symbol)
      validate_configuration!
      all_prices = price_all
      find_stock_by_symbol(all_prices, symbol)
    end

    def prices(symbols)
      validate_configuration!
      all_prices = price_all
      symbols_array = Array(symbols)
      all_prices.select { |stock| symbols_array.any? { |sym| match_symbol?(stock, sym) } }
    end

    def price_all
      validate_configuration!
      Rails.cache.fetch("latest_stock_price_all", expires_in: 5.minutes) do
        Client.new.request("/any")
      end
    end

    private

    def validate_configuration!
      raise ConfigurationError, 'API key is required' unless configuration.api_key
    end

    def find_stock_by_symbol(stocks, symbol)
      stocks.find { |stock| match_symbol?(stock, symbol) }
    end

    def match_symbol?(stock, symbol)
      return false unless stock.is_a?(Hash)
      
      stock_symbol = stock['symbol'] || stock[:symbol]
      stock_identifier = stock['identifier'] || stock[:identifier]
      
      return false unless stock_symbol || stock_identifier
      
      symbol_upcase = symbol.to_s.upcase
      [stock_symbol, stock_identifier].compact.any? do |s|
        s.to_s.upcase.include?(symbol_upcase) || symbol_upcase.include?(s.to_s.upcase)
      end
    end
  end
end
