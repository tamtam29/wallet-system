require 'net/http'
require 'json'

module LatestStockPrice
  class Client
    def initialize
      @config = LatestStockPrice.configuration
    end

    def request(path)
      uri = URI("https://#{@config.api_host}#{path}")
      
      http = Net::HTTP.new(uri.hostname, uri.port)
      http.use_ssl = true
      http.read_timeout = @config.timeout

      request = Net::HTTP::Get.new(uri)
      request['X-RapidAPI-Key'] = @config.api_key
      request['X-RapidAPI-Host'] = @config.api_host

      response = http.request(request)
      
      handle_response(response)
    rescue Net::TimeoutError => e
      raise ApiError, "Request timeout: #{e.message}"
    rescue => e
      raise ApiError, "Request failed: #{e.message}"
    end

    private

    def handle_response(response)
      case response.code.to_i
      when 200
        parsed_response = JSON.parse(response.body)
        # Ensure we always return an array
        parsed_response.is_a?(Array) ? parsed_response : [parsed_response].compact
      when 401
        raise ApiError, 'Unauthorized - check your API key'
      when 403
        raise ApiError, 'Forbidden - check your API key permissions'
      when 429
        raise ApiError, 'Rate limit exceeded'
      else
        raise ApiError, "HTTP #{response.code}: #{response.message}"
      end
    rescue JSON::ParserError => e
      raise ApiError, "Invalid JSON response: #{e.message}"
    end
  end
end
