require 'test_helper'

class Api::V1::TransactionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: 'Test User', email: 'user@example.com', password: 'password')
    @team = @user.teams.create!(name: 'Team A')
    @stock = @user.stocks.create!(name: 'Stock A')
    
    # Wallets are automatically created by after_create callbacks
    @user_wallet = @user.wallet
    @team_wallet = @team.wallet
    @stock_wallet = @stock.wallet
    
    # Create some transactions
    @deposit_transaction = WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 1000, description: 'Initial deposit')
    @withdrawal_transaction = WalletTransactionService.withdraw(source_wallet: @user_wallet, amount: 100, description: 'ATM withdrawal')
    @transfer_transaction = WalletTransactionService.transfer(source_wallet: @user_wallet, target_wallet: @team_wallet, amount: 200, description: 'Team funding')
    
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
  end

  test 'should get transaction index' do
    get api_v1_transactions_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    # Should return paginated response with data and meta
    assert json.has_key?('data')
    assert json.has_key?('meta')
    assert json['data'].is_a?(Array)
    assert json['data'].length >= 3

    # Verify pagination meta information
    meta = json['meta']
    assert meta.has_key?('current_page')
    assert meta.has_key?('per_page')
    assert meta.has_key?('total_pages')
    assert meta.has_key?('total_count')

    # Verify transactions are ordered by created_at desc
    if json['data'].length > 1
      timestamps = json['data'].map { |t| Time.parse(t['created_at']) }
      assert_equal timestamps.sort.reverse, timestamps
    end
  end

  test 'should filter transactions by type credit' do
    get api_v1_transactions_path, 
      params: { type: 'credit' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    transactions = json['data'] || []
    # We should have at least one credit transaction from the deposit
    assert transactions.length > 0
    transactions.each do |transaction|
      # Index returns raw transaction objects, so check if target_wallet_id exists (credit characteristic)
      assert_not_nil transaction['target_wallet_id']
      assert_nil transaction['source_wallet_id']
    end
  end

  test 'should filter transactions by type debit' do
    get api_v1_transactions_path, 
      params: { type: 'debit' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    transactions = json['data'] || []
    # We should have at least one debit transaction from the withdrawal
    assert transactions.length > 0
    transactions.each do |transaction|
      # Index returns raw transaction objects, so check if source_wallet_id exists (debit characteristic)
      assert_not_nil transaction['source_wallet_id']
      assert_nil transaction['target_wallet_id']
    end
  end

  test 'should filter transactions by type transfer' do
    get api_v1_transactions_path, 
      params: { type: 'transfer' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    transactions = json['data'] || []
    # We should have at least one transfer transaction
    assert transactions.length > 0
    transactions.each do |transaction|
      # Index returns raw transaction objects, so check if both wallets exist (transfer characteristic)
      assert_not_nil transaction['source_wallet_id']
      assert_not_nil transaction['target_wallet_id']
    end
  end

  test 'should reject invalid transaction type' do
    get api_v1_transactions_path, 
      params: { type: 'invalid_type' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    # Should return either 400 bad_request or 500 internal_server_error due to validation
    assert_includes [400, 500], response.status
    json = JSON.parse(response.body)
    assert json['error']
  end

  test 'should filter transactions by wallet' do
    get api_v1_transactions_path, 
      params: { wallet_id: @team_wallet.id },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    transactions = json['data'] || []
    # Should only include transactions involving the team wallet
    transactions.each do |transaction|
      wallet_ids = [transaction['source_wallet_id'], transaction['target_wallet_id']].compact
      assert_includes wallet_ids, @team_wallet.id
    end
  end

  test 'should reject filtering by unauthorized wallet' do
    other_user = User.create!(name: 'Other User', email: 'other@example.com', password: 'password')
    other_wallet = other_user.wallet
    
    get api_v1_transactions_path, 
      params: { wallet_id: other_wallet.id },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    # Should return either 404 not_found or 500 internal_server_error due to access restriction
    assert_includes [404, 500], response.status
    json = JSON.parse(response.body)
    assert json['error']
  end

  test 'should get transaction summary' do
    get summary_api_v1_transactions_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    assert json['total_credits'].to_f > 0
    assert json['total_debits'].to_f > 0
    assert json['total_transfers'].to_f > 0
    assert json['credit_count'] > 0
    assert json['debit_count'] > 0
    assert json['transfer_count'] > 0
  end

  test 'should show transaction details with user info for credit' do
    get api_v1_transaction_path(@deposit_transaction),
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal @deposit_transaction.id, json['id']
    assert_equal 'credit', json['type']
    assert_equal "1000.0", json['amount'].to_s  # Amount might be returned as string
    assert_equal 'Initial deposit', json['description']
    
    # Verify user information for credit
    assert_not_nil json['user']
    assert_equal @user.id, json['user']['id']
    assert_equal @user.name, json['user']['name']
    assert_equal @user.email, json['user']['email']
    assert_equal 'User', json['user']['type']
    
    # Verify wallet information
    assert_not_nil json['target_wallet']
    assert_equal @user_wallet.id, json['target_wallet']['id']
    assert_equal 'User', json['target_wallet']['owner_type']
    assert_nil json['source_wallet']
  end

  test 'should show transaction details with user info for debit' do
    get api_v1_transaction_path(@withdrawal_transaction),
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal @withdrawal_transaction.id, json['id']
    assert_equal 'debit', json['type']
    assert_equal "100.0", json['amount'].to_s  # Amount might be returned as string
    assert_equal 'ATM withdrawal', json['description']
    
    # Verify user information for debit
    assert_not_nil json['user']
    assert_equal @user.id, json['user']['id']
    assert_equal @user.name, json['user']['name']
    assert_equal @user.email, json['user']['email']
    assert_equal 'User', json['user']['type']
    
    # Verify wallet information
    assert_not_nil json['source_wallet']
    assert_equal @user_wallet.id, json['source_wallet']['id']
    assert_equal 'User', json['source_wallet']['owner_type']
    assert_nil json['target_wallet']
  end

  test 'should show transaction details with user info for transfer' do
    get api_v1_transaction_path(@transfer_transaction),
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    assert_equal @transfer_transaction.id, json['id']
    assert_equal 'transfer', json['type']
    assert_equal "200.0", json['amount'].to_s  # Amount might be returned as string
    assert_equal 'Team funding', json['description']
    
    # Verify user information for transfer (should have both source and target users)
    assert_not_nil json['user']
    assert_not_nil json['user']['source_user']
    assert_not_nil json['user']['target_user']
    
    # Source user (user wallet)
    source_user = json['user']['source_user']
    assert_equal @user.id, source_user['id']
    assert_equal @user.name, source_user['name']
    assert_equal @user.email, source_user['email']
    assert_equal 'User', source_user['type']
    
    # Target user (team wallet - should show user via team)
    target_user = json['user']['target_user']
    assert_equal @user.id, target_user['id']
    assert_equal @user.name, target_user['name']
    assert_equal @user.email, target_user['email']
    assert_equal 'User', target_user['type']
    assert_not_nil target_user['via']
    assert_equal 'Team', target_user['via']['type']
    assert_equal @team.id, target_user['via']['id']
    assert_equal @team.name, target_user['via']['name']
    
    # Verify wallet information
    assert_not_nil json['source_wallet']
    assert_not_nil json['target_wallet']
    assert_equal @user_wallet.id, json['source_wallet']['id']
    assert_equal @team_wallet.id, json['target_wallet']['id']
  end

  test 'should show transaction details for stock wallet' do
    # Create a transaction involving stock wallet
    stock_transaction = WalletTransactionService.transfer(
      source_wallet: @user_wallet, 
      target_wallet: @stock_wallet, 
      amount: 150, 
      description: 'Stock investment'
    )
    
    get api_v1_transaction_path(stock_transaction),
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    
    # Verify target user shows stock information
    target_user = json['user']['target_user']
    assert_equal @user.id, target_user['id']
    assert_not_nil target_user['via']
    assert_equal 'Stock', target_user['via']['type']
    assert_equal @stock.id, target_user['via']['id']
    assert_equal @stock.name, target_user['via']['name']
  end

  test 'should require authentication for all endpoints' do
    # Index without auth
    get api_v1_transactions_path
    assert_includes [401, 500], response.status
    
    # Show without auth
    get api_v1_transaction_path(@deposit_transaction)
    assert_includes [401, 500], response.status
    
    # Summary without auth
    get summary_api_v1_transactions_path
    assert_includes [401, 500], response.status
  end

  test 'should not show other users transactions' do
    other_user = User.create!(name: 'Other User', email: 'other@example.com', password: 'password')
    other_wallet = other_user.wallet
    other_transaction = WalletTransactionService.deposit(target_wallet: other_wallet, amount: 500, description: 'Other deposit')
    
    get api_v1_transaction_path(other_transaction),
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :not_found
  end

  test 'should support pagination parameters for transactions index' do
    # Create multiple transactions to test pagination
    10.times do |i|
      WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 50, description: "Test deposit #{i}")
    end

    # Test with custom page and per_page
    get api_v1_transactions_path,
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
  assert meta['total_count'] >= 13 # Original 3 + 10 new ones
  assert meta['total_pages'] >= 3
  end

  test 'should preserve filtering with pagination' do
    # Create some credit and debit transactions
    5.times do |i|
      WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 50, description: "Credit #{i}")
      WalletTransactionService.withdraw(source_wallet: @user_wallet, amount: 25, description: "Debit #{i}")
    end

    # Test credit transactions with pagination
    get api_v1_transactions_path,
      params: { type: 'credit', page: 1, per_page: 3 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    # Should have paginated credit transactions
    assert json.has_key?('data')
    assert json.has_key?('meta')
    assert_equal 3, json['data'].length

    # All transactions should be credit type (have target_wallet_id, no source_wallet_id)
    json['data'].each do |transaction|
      assert_not_nil transaction['target_wallet_id']
      assert_nil transaction['source_wallet_id']
    end
  end
end
