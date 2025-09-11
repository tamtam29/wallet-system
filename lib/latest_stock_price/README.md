# LatestStockPrice Library

A Ruby library for fetching stock prices from the Latest Stock Price API via RapidAPI.

## Installation

The library is included in the `lib/` folder of this Rails application.

## Configuration

Configure the library in an initializer:

```ruby
# config/initializers/latest_stock_price.rb
LatestStockPrice.configure do |config|
  config.api_key = ENV['RAPIDAPI_KEY']  # Required
  config.api_host = 'latest-stock-price.p.rapidapi.com'  # Default
  config.timeout = 30  # Default timeout in seconds
end
```

## Environment Variables

Set your RapidAPI key:
```bash
export RAPIDAPI_KEY=your_rapidapi_key_here
```

## Usage

### Get price for a single stock
```ruby
price = LatestStockPrice.price('NIFTY')
```

### Get prices for multiple stocks
```ruby
prices = LatestStockPrice.prices(['NIFTY', 'SENSEX'])
# or
prices = LatestStockPrice.prices('NIFTY,SENSEX')
```

### Get all available prices
```ruby
all_prices = LatestStockPrice.price_all
```

## Error Handling

The library includes comprehensive error handling:

```ruby
begin
  price = LatestStockPrice.price('INVALID')
rescue LatestStockPrice::ConfigurationError => e
  puts "Configuration error: #{e.message}"
rescue LatestStockPrice::ApiError => e
  puts "API error: #{e.message}"
end
```

## Error Types

- `LatestStockPrice::ConfigurationError` - Missing or invalid configuration
- `LatestStockPrice::ApiError` - API request failures, timeouts, or HTTP errors

## Testing

Run the tests:
```bash
rails test test/lib/latest_stock_price_test.rb
```

## Features

- **Gem-style architecture** with proper module structure
- **Configuration management** with sensible defaults
- **Comprehensive error handling** with custom exception classes
- **HTTP timeout support** to prevent hanging requests
- **Proper JSON parsing** with error handling
- **Rate limiting awareness** with appropriate error messages
- **Unit tests** included

## API Reference

The library wraps the Latest Stock Price API from RapidAPI:
https://rapidapi.com/suneetk92/api/latest-stock-price
