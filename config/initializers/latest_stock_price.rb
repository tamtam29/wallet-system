# Load the LatestStockPrice library
require_relative '../../lib/latest_stock_price'

LatestStockPrice.configure do |config|
  config.api_key = ENV['RAPIDAPI_KEY']
  config.api_host = ENV['RAPIDAPI_HOST']
  config.timeout = 30
end
