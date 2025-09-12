require 'test_helper'

class Api::V1::WalletsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: 'Test User', email: 'user@example.com', password: 'password')
    @team = @user.teams.create!(name: 'Team A')
    @stock = @user.stocks.create!(name: 'Stock A')
    # Wallets are automatically created by after_create callbacks
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
  end

  test 'should get all balances' do
    get my_all_balances_api_v1_wallet_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    assert json['user']
    assert json['teams'].is_a?(Array)
    assert json['stocks'].is_a?(Array)
  end

  test 'should deposit to user wallet' do
    post my_wallet_deposit_api_v1_wallet_path, 
      params: { amount: 100 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    @user.wallet.reload
    assert_equal 100, @user.wallet.balance.to_f
  end

  test 'should withdraw from team wallet' do
    post my_teams_wallet_deposit_api_v1_wallet_path(@team), 
      params: { amount: 100 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    post my_teams_wallet_withdraw_api_v1_wallet_path(@team), 
      params: { amount: 50 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    @team.wallet.reload
    assert_equal 50, @team.wallet.balance.to_f
  end

  test 'should transfer between wallets' do
    post my_wallet_deposit_api_v1_wallet_path, 
      params: { amount: 100 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    post transfer_api_v1_wallet_path, 
      params: { 
        source_wallet_id: @user.wallet.id,
        target_wallet_id: @team.wallet.id, 
        amount: 60 
      },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    @user.wallet.reload
    @team.wallet.reload
    assert_equal 40, @user.wallet.balance.to_f
    assert_equal 60, @team.wallet.balance.to_f
  end
end
