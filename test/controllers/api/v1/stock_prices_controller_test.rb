require 'test_helper'

class Api::V1::StockPricesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: 'Test User', email: 'stockuser@example.com', password: 'password')
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
    
    # Mock stock price data
    @mock_stock_data = [
      {
        'symbol' => 'NIFTY',
        'identifier' => 'NIFTY',
        'last_price' => 18500.75,
        'day_change' => 125.30,
        'day_change_percent' => 0.68
      },
      {
        'symbol' => 'SENSEX',
        'identifier' => 'SENSEX', 
        'last_price' => 62000.45,
        'day_change' => -85.20,
        'day_change_percent' => -0.14
      },
      {
        'symbol' => 'RELIANCE',
        'identifier' => 'RELIANCE',
        'last_price' => 2450.80,
        'day_change' => 15.60,
        'day_change_percent' => 0.64
      }
    ]
  end

  test 'should get single stock price with valid symbol' do
    # Mock the LatestStockPrice.price method
    LatestStockPrice.stubs(:price).with('NIFTY').returns(@mock_stock_data.first)
    
    get api_v1_stock_prices_price_path,
      params: { symbol: 'NIFTY' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal 'NIFTY', json['symbol']
    assert json['data'].present?
    assert_equal 18500.75, json['data']['last_price']
    assert_equal 'NIFTY', json['data']['symbol']
  end

  test 'should return error when symbol parameter is missing' do
    get api_v1_stock_prices_price_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :internal_server_error # The controller raises an error that gets caught as 500
    json = JSON.parse(response.body)
    
    assert json['error']
    assert_equal 'server error', json['message']
  end

  test 'should get multiple stock prices with valid symbols' do
    # Mock the LatestStockPrice.prices method
    expected_symbols = ['NIFTY', 'SENSEX']
    LatestStockPrice.stubs(:prices).with(expected_symbols).returns(@mock_stock_data.first(2))
    
    get api_v1_stock_prices_prices_path,
      params: { symbols: 'NIFTY,SENSEX' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal expected_symbols, json['symbols']
    assert json['data'].present?
    assert_equal 2, json['data'].length
    assert_equal 'NIFTY', json['data'][0]['symbol']
    assert_equal 'SENSEX', json['data'][1]['symbol']
  end

  test 'should handle symbols with spaces in prices endpoint' do
    expected_symbols = ['NIFTY', 'SENSEX', 'RELIANCE']
    LatestStockPrice.stubs(:prices).with(expected_symbols).returns(@mock_stock_data)
    
    get api_v1_stock_prices_prices_path,
      params: { symbols: ' NIFTY , SENSEX , RELIANCE ' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal expected_symbols, json['symbols']
    assert_equal 3, json['data'].length
  end

  test 'should return error when symbols parameter is missing' do
    get api_v1_stock_prices_prices_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :internal_server_error # The controller raises an error that gets caught as 500
    json = JSON.parse(response.body)
    
    assert json['error']
    assert_equal 'server error', json['message']
  end

  test 'should get all stock prices' do
    # Mock the LatestStockPrice.price_all method
    LatestStockPrice.stubs(:price_all).returns(@mock_stock_data)
    
    get api_v1_stock_prices_all_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    assert json['data'].present?
    assert_equal 3, json['data'].length
    assert_equal 'NIFTY', json['data'][0]['symbol']
    assert_equal 'SENSEX', json['data'][1]['symbol']
    assert_equal 'RELIANCE', json['data'][2]['symbol']
  end

  test 'should require authentication for price endpoint' do
    get api_v1_stock_prices_price_path,
      params: { symbol: 'NIFTY' }
    
    assert_response :internal_server_error # Authentication error gets caught as 500
    json = JSON.parse(response.body)
    
    assert json['error']
    assert_equal 'server error', json['message']
  end

  test 'should require authentication for prices endpoint' do
    get api_v1_stock_prices_prices_path,
      params: { symbols: 'NIFTY,SENSEX' }
    
    assert_response :internal_server_error # Authentication error gets caught as 500
    json = JSON.parse(response.body)
    
    assert json['error']
    assert_equal 'server error', json['message']
  end

  test 'should require authentication for all endpoint' do
    get api_v1_stock_prices_all_path
    
    assert_response :internal_server_error # Authentication error gets caught as 500
    json = JSON.parse(response.body)
    
    assert json['error']
    assert_equal 'server error', json['message']
  end

  test 'should handle LatestStockPrice service errors gracefully' do
    # Mock a service error
    LatestStockPrice.stubs(:price).raises(LatestStockPrice::ApiError, 'External API error')
    
    get api_v1_stock_prices_price_path,
      params: { symbol: 'INVALID' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :bad_gateway # API errors return 502
    json = JSON.parse(response.body)
    
    assert json['error']
    assert_match(/API error/, json['message'])
  end

  test 'should return null when stock symbol not found' do
    # Mock returning nil for unknown symbol
    LatestStockPrice.stubs(:price).with('UNKNOWN').returns(nil)
    
    get api_v1_stock_prices_price_path,
      params: { symbol: 'UNKNOWN' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal 'UNKNOWN', json['symbol']
    assert_nil json['data']
  end

  test 'should return empty array when no symbols match in prices endpoint' do
    # Mock returning empty array for unknown symbols
    LatestStockPrice.stubs(:prices).with(['UNKNOWN1', 'UNKNOWN2']).returns([])
    
    get api_v1_stock_prices_prices_path,
      params: { symbols: 'UNKNOWN1,UNKNOWN2' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal ['UNKNOWN1', 'UNKNOWN2'], json['symbols']
    assert_equal [], json['data']
  end
end
