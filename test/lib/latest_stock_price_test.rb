require 'test_helper'

class LatestStockPriceTest < ActiveSupport::TestCase
  setup do
    @original_api_key = LatestStockPrice.configuration.api_key
    LatestStockPrice.configuration.api_key = 'test_key'
  end

  teardown do
    LatestStockPrice.configuration.api_key = @original_api_key
  end

  test 'price method exists' do
    assert_respond_to LatestStockPrice, :price
  end

  test 'prices method exists' do
    assert_respond_to LatestStockPrice, :prices
  end

  test 'price_all method exists' do
    assert_respond_to LatestStockPrice, :price_all
  end

  test 'configuration can be set' do
    LatestStockPrice.configure do |config|
      config.api_key = 'new_key'
      config.timeout = 60
    end

    assert_equal 'new_key', LatestStockPrice.configuration.api_key
    assert_equal 60, LatestStockPrice.configuration.timeout
  end

  test 'raises error when api_key is missing' do
    LatestStockPrice.configuration.api_key = nil
    
    assert_raises(LatestStockPrice::ConfigurationError) do
      LatestStockPrice.price('NIFTY')
    end
  end
end
