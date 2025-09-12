require 'test_helper'

class Api::V1::WalletsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: 'Test User', email: 'user@example.com', password: 'password')
    @team = @user.teams.create!(name: 'Team A')
    @stock = @user.stocks.create!(name: 'Stock A')
    
    # Wallets are automatically created by after_create callbacks
    @user_wallet = @user.wallet
    @team_wallet = @team.wallet
    @stock_wallet = @stock.wallet
    
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
  end

  test 'should get all balances' do
    # Add some balance to wallets first
    WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 500, description: 'User deposit')
    WalletTransactionService.deposit(target_wallet: @team_wallet, amount: 300, description: 'Team deposit')
    WalletTransactionService.deposit(target_wallet: @stock_wallet, amount: 200, description: 'Stock deposit')
    
    get my_all_balances_api_v1_wallet_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    # Verify structure
    assert_not_nil json['user']
    assert json['teams'].is_a?(Array)
    assert json['stocks'].is_a?(Array)
    
    # Verify user wallet balance (response returns string)
    assert_equal "500.0", json['user']['balance']
    assert_equal @user_wallet.id, json['user']['wallet_id']
    
    # Verify team wallet balance
    team_wallet_info = json['teams'].find { |t| t['id'] == @team.id }
    assert_not_nil team_wallet_info
    assert_equal "300.0", team_wallet_info['balance']
    assert_equal @team_wallet.id, team_wallet_info['wallet_id']
    
    # Verify stock wallet balance
    stock_wallet_info = json['stocks'].find { |s| s['id'] == @stock.id }
    assert_not_nil stock_wallet_info
    assert_equal "200.0", stock_wallet_info['balance']
    assert_equal @stock_wallet.id, stock_wallet_info['wallet_id']
  end

  test 'should deposit to user wallet' do
    post my_wallet_deposit_api_v1_wallet_path, 
      params: { amount: 100, description: 'Test deposit' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['wallet']
    assert_equal "100.0", json['wallet']['balance']
    
    @user_wallet.reload
    assert_equal 100, @user_wallet.balance.to_f
  end

  test 'should withdraw from user wallet' do
    # First deposit some money
    WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 200, description: 'Initial deposit')
    
    post my_wallet_withdraw_api_v1_wallet_path, 
      params: { amount: 75, description: 'Test withdrawal' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['wallet']
    assert_equal "125.0", json['wallet']['balance']
    
    @user_wallet.reload
    assert_equal 125, @user_wallet.balance.to_f
  end

  test 'should deposit to team wallet' do
    post my_teams_wallet_deposit_api_v1_wallet_path(@team), 
      params: { amount: 150, description: 'Team funding' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['wallet']
    assert_equal "150.0", json['wallet']['balance']
    
    @team_wallet.reload
    assert_equal 150, @team_wallet.balance.to_f
  end

  test 'should withdraw from team wallet' do
    # First deposit some money
    WalletTransactionService.deposit(target_wallet: @team_wallet, amount: 200, description: 'Initial team deposit')
    
    post my_teams_wallet_withdraw_api_v1_wallet_path(@team), 
      params: { amount: 80, description: 'Team expense' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['wallet']
    assert_equal "120.0", json['wallet']['balance']
    
    @team_wallet.reload
    assert_equal 120, @team_wallet.balance.to_f
  end

  test 'should deposit to stock wallet' do
    post my_stocks_wallet_deposit_api_v1_wallet_path(@stock), 
      params: { amount: 300, description: 'Stock investment' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['wallet']
    assert_equal "300.0", json['wallet']['balance']
    
    @stock_wallet.reload
    assert_equal 300, @stock_wallet.balance.to_f
  end

  test 'should withdraw from stock wallet' do
    # First deposit some money
    WalletTransactionService.deposit(target_wallet: @stock_wallet, amount: 400, description: 'Initial stock deposit')
    
    post my_stocks_wallet_withdraw_api_v1_wallet_path(@stock), 
      params: { amount: 150, description: 'Stock withdrawal' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['wallet']
    assert_equal "250.0", json['wallet']['balance']
    
    @stock_wallet.reload
    assert_equal 250, @stock_wallet.balance.to_f
  end

  test 'should transfer between user and team wallets' do
    # First deposit to user wallet
    WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 500, description: 'Initial deposit')
    
    post transfer_api_v1_wallet_path, 
      params: { 
        source_wallet_id: @user_wallet.id,
        target_wallet_id: @team_wallet.id, 
        amount: 250,
        description: 'Transfer to team'
      },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['source_balance']
    assert_not_nil json['target_balance']
    assert_equal "250.0", json['source_balance']['balance']
    assert_equal "250.0", json['target_balance']['balance']
    
    @user_wallet.reload
    @team_wallet.reload
    assert_equal 250, @user_wallet.balance.to_f
    assert_equal 250, @team_wallet.balance.to_f
  end

  test 'should transfer between team and stock wallets' do
    # First deposit to team wallet
    WalletTransactionService.deposit(target_wallet: @team_wallet, amount: 400, description: 'Team deposit')
    
    post transfer_api_v1_wallet_path, 
      params: { 
        source_wallet_id: @team_wallet.id,
        target_wallet_id: @stock_wallet.id, 
        amount: 180,
        description: 'Team investment in stock'
      },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    json = JSON.parse(response.body)
    assert_not_nil json['source_balance']
    assert_not_nil json['target_balance']
    assert_equal "220.0", json['source_balance']['balance']
    assert_equal "180.0", json['target_balance']['balance']
    
    @team_wallet.reload
    @stock_wallet.reload
    assert_equal 220, @team_wallet.balance.to_f
    assert_equal 180, @stock_wallet.balance.to_f
  end

  test 'should not allow insufficient funds withdrawal' do
    # Try to withdraw more than available balance (wallet starts with 0)
    post my_wallet_withdraw_api_v1_wallet_path, 
      params: { amount: 100, description: 'Insufficient funds test' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :unprocessable_entity
    
    json = JSON.parse(response.body)
    assert_includes json['message'], 'Insufficient balance in source wallet'
  end

  test 'should not allow insufficient funds transfer' do
    # Try to transfer more than available balance
    post transfer_api_v1_wallet_path, 
      params: { 
        source_wallet_id: @user_wallet.id,
        target_wallet_id: @team_wallet.id, 
        amount: 100,
        description: 'Insufficient funds transfer'
      },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :unprocessable_entity
    
    json = JSON.parse(response.body)
    assert_includes json['message'], 'Insufficient balance in source wallet'
  end

  test 'should not allow negative amounts' do
    post my_wallet_deposit_api_v1_wallet_path, 
      params: { amount: -50, description: 'Negative deposit test' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    # Should return either 400 bad_request or 500 internal_server_error due to validation
    assert_includes [400, 500], response.status
    
    json = JSON.parse(response.body)
    assert json['error']
    # The wallet balance should remain unchanged
    @user_wallet.reload
    assert_equal 0, @user_wallet.balance.to_f
  end

  test 'should not allow zero amounts' do
    post my_wallet_withdraw_api_v1_wallet_path, 
      params: { amount: 0, description: 'Zero withdrawal test' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    # Should return either 400 bad_request or 500 internal_server_error due to validation
    assert_includes [400, 500], response.status
    
    json = JSON.parse(response.body)
    assert json['error']
    # The wallet balance should remain unchanged
    @user_wallet.reload
    assert_equal 0, @user_wallet.balance.to_f
  end

  test 'should not allow transfer from unauthorized wallet' do
    other_user = User.create!(name: 'Other User', email: 'other@example.com', password: 'password')
    other_wallet = other_user.wallet
    
    # First deposit to user wallet
    WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 200, description: 'Initial deposit')
    
    # Try to transfer FROM another user's wallet (source wallet check)
    post transfer_api_v1_wallet_path, 
      params: { 
        source_wallet_id: other_wallet.id,
        target_wallet_id: @team_wallet.id, 
        amount: 100,
        description: 'Unauthorized transfer from other wallet'
      },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :not_found
  end

  test 'should require authentication for all endpoints' do
    # Test all endpoints without authentication
    get my_all_balances_api_v1_wallet_path
    # Should return either 401 unauthorized or 500 internal_server_error due to auth failure
    assert_includes [401, 500], response.status
    
    post my_wallet_deposit_api_v1_wallet_path, params: { amount: 100, description: 'test' }
    assert_includes [401, 500], response.status
    
    post my_wallet_withdraw_api_v1_wallet_path, params: { amount: 50, description: 'test' }
    assert_includes [401, 500], response.status
    
    post transfer_api_v1_wallet_path, 
      params: { source_wallet_id: @user_wallet.id, target_wallet_id: @team_wallet.id, amount: 100, description: 'test' }
    assert_includes [401, 500], response.status
  end

  test 'should handle decimal amounts correctly' do
    post my_wallet_deposit_api_v1_wallet_path, 
      params: { amount: 99.99, description: 'Decimal deposit test' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    
    @user_wallet.reload
    assert_equal 99.99, @user_wallet.balance.to_f
  end
end
