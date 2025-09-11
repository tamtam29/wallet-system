module LatestStockPrice
  class Configuration
    attr_accessor :api_key, :api_host, :timeout

    def initialize
      @api_host = ENV['RAPIDAPI_HOST']
      @timeout = 30
      @api_key = ENV['RAPIDAPI_KEY']
    end
  end
end
