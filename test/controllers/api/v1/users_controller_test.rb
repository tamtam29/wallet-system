require 'test_helper'

class Api::V1::UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: 'user6@example.com', password: 'password', name: 'User Six')
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
  end

  test 'should get users index' do
    # Create additional users for testing with unique emails
    User.create!(email: "user1_#{SecureRandom.hex(4)}@example.com", password: 'password', name: 'User One')
    User.create!(email: "user2_#{SecureRandom.hex(4)}@example.com", password: 'password', name: 'User Two')
    
    get api_v1_users_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    # Should return paginated response with data and meta
    assert json.has_key?('data')
    assert json.has_key?('meta')
    assert json['data'].is_a?(Array)
    assert json['data'].length >= 3 # Our user plus 2 created
    
    # Verify pagination meta information
    meta = json['meta']
    assert meta.has_key?('current_page')
    assert meta.has_key?('per_page')
    assert meta.has_key?('total_pages')
    assert meta.has_key?('total_count')
  end

  test 'should create user' do
    assert_difference('User.count') do
      post api_v1_users_path, 
        params: { user: { email: 'newuser@example.com', password: 'password', name: 'New User' } },
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    assert_response :created
  end

  test 'should show user' do
    get api_v1_user_path(@user),
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal @user.email, json['email']
  end

  test 'should update user' do
    put api_v1_user_path(@user), 
      params: { user: { name: 'Updated Name' } },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    @user.reload
    assert_equal 'Updated Name', @user.name
  end

  test 'should delete user' do
    assert_difference('User.count', -1) do
      delete api_v1_user_path(@user),
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    assert_response :no_content
  end

  test 'should support pagination parameters for users index' do
    # Create multiple users to test pagination with unique emails
    15.times do |i|
      User.create!(email: "user#{i}_#{SecureRandom.hex(4)}@example.com", password: 'password', name: "User #{i}")
    end

    # Test with custom page and per_page
    get api_v1_users_path,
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
    assert meta['total_count'] >= 16 # At least our main user + 15 created
    assert meta['total_pages'] >= 4
  end
end
