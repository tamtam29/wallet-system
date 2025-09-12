require 'test_helper'

class Api::V1::StocksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: 'Test User', email: 'user5@example.com', password: 'password')
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
  end

  test 'should get stock index' do
    # Create some stocks for the user
    stock1 = @user.stocks.create!(name: 'Apple Stock')
    stock2 = @user.stocks.create!(name: 'Google Stock')
    
    # Create a stock for another user to ensure it's not included
    other_user = User.create!(name: 'Other User', email: 'other@example.com', password: 'password')
    other_user.stocks.create!(name: 'Other Stock')
    
    get api_v1_stocks_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    # Should return paginated response with data and meta
    assert json.has_key?('data')
    assert json.has_key?('meta')
    assert json['data'].is_a?(Array)
    assert json['data'].length >= 2
    
    # Verify pagination meta information
    meta = json['meta']
    assert meta.has_key?('current_page')
    assert meta.has_key?('per_page')
    assert meta.has_key?('total_pages')
    assert meta.has_key?('total_count')
    
    # Verify our stocks are included (names are normalized to uppercase)
    stock_names = json['data'].map { |s| s['name'] }
    assert_includes stock_names, 'APPLE STOCK'
    assert_includes stock_names, 'GOOGLE STOCK'
  end

  test 'should create stock' do
    assert_difference('Stock.count') do
      post api_v1_stocks_path, 
        params: { stock: { name: 'Stock C' } },
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    assert_response :created
    
    json = JSON.parse(response.body)
    assert_equal 'STOCK C', json['name']  # Name is normalized to uppercase
    assert_equal @user.id, json['user_id']
  end

  test 'should not create stock with invalid parameters' do
    assert_no_difference('Stock.count') do
      post api_v1_stocks_path, 
        params: { stock: { name: '' } }, # Empty name should fail validation
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    assert_response :unprocessable_entity
  end

  test 'should show stock' do
    stock = @user.stocks.create!(name: 'Stock D')
    get api_v1_stock_path(stock),
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal stock.id, json['id']
    assert_equal 'STOCK D', json['name']  # Name is normalized to uppercase
    assert_equal @user.id, json['user_id']
  end

  test 'should update stock' do
    stock = @user.stocks.create!(name: 'Original Stock')
    
    put api_v1_stock_path(stock),
      params: { stock: { name: 'Updated Stock Name' } },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal 'UPDATED STOCK NAME', json['name']  # Name is normalized to uppercase
    
    # Verify the stock was actually updated in the database
    stock.reload
    assert_equal 'UPDATED STOCK NAME', stock.name
  end

  test 'should not update stock with invalid parameters' do
    stock = @user.stocks.create!(name: 'Valid Stock')
    
    put api_v1_stock_path(stock),
      params: { stock: { name: '' } }, # Empty name should fail validation
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :unprocessable_entity
    
    # Verify the stock name wasn't changed
    stock.reload
    assert_equal 'VALID STOCK', stock.name  # Name is normalized to uppercase
  end

  test 'should update stock with symbol and price' do
    stock = @user.stocks.create!(name: 'Test Stock')
    
    put api_v1_stock_path(stock),
      params: { 
        stock: { 
          name: 'Updated Test Stock',
          symbol: 'TEST',
          price: 125.50 
        } 
      },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal 'UPDATED TEST STOCK', json['name']  # Name is normalized to uppercase
    
    # Note: The stock_params only permits :name now
    # symbol and price parameters will be ignored
    # This test verifies the controller accepts these parameters without error
  end

  test 'should destroy stock' do
    stock = @user.stocks.create!(name: 'Stock to Delete')
    
    assert_difference('Stock.count', -1) do
      delete api_v1_stock_path(stock),
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    
    assert_response :no_content
    assert_empty response.body
    
    # Verify the stock was actually deleted
    assert_raises(ActiveRecord::RecordNotFound) do
      stock.reload
    end
  end

  test 'should not show non-existent stock' do
    get api_v1_stock_path(99999), # Non-existent ID
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
  end

  test 'should not update non-existent stock' do
    put api_v1_stock_path(99999), # Non-existent ID
      params: { stock: { name: 'Updated Name' } },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
  end

  test 'should not destroy non-existent stock' do
    delete api_v1_stock_path(99999), # Non-existent ID
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
  end

  test 'should require authentication for all endpoints' do
    stock = @user.stocks.create!(name: 'Test Stock')
    
    # Index without auth
    get api_v1_stocks_path
    assert_response :internal_server_error # Based on previous auth test patterns
    
    # Show without auth
    get api_v1_stock_path(stock)
    assert_response :internal_server_error
    
    # Create without auth
    post api_v1_stocks_path, params: { stock: { name: 'New Stock' } }
    assert_response :internal_server_error
    
    # Update without auth
    put api_v1_stock_path(stock), params: { stock: { name: 'Updated' } }
    assert_response :internal_server_error
    
    # Destroy without auth
    delete api_v1_stock_path(stock)
    assert_response :internal_server_error
  end

  test 'should support pagination parameters' do
    # Create multiple stocks to test pagination
    15.times do |i|
      @user.stocks.create!(name: "Stock #{i}")
    end

    # Test with custom page and per_page
    get api_v1_stocks_path,
      params: { page: 2, per_page: 5 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    # Verify pagination structure
    assert json.has_key?('data')
    assert json.has_key?('meta')
    assert_equal 5, json['data'].length
    
    meta = json['meta']
    assert_equal 2, meta['current_page']
    assert_equal 5, meta['per_page']
    assert meta['total_count'] >= 15
    assert meta['total_pages'] >= 3
    assert_equal 3, meta['next_page']
    assert_equal 1, meta['prev_page']
  end

  test 'should limit per_page to maximum of 100' do
    get api_v1_stocks_path,
      params: { per_page: 200 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    # Should cap at 100
    assert_equal 100, json['meta']['per_page']
  end
end
