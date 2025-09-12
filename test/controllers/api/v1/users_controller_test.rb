require 'test_helper'

class Api::V1::UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: 'user6@example.com', password: 'password', name: 'User Six')
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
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
end
