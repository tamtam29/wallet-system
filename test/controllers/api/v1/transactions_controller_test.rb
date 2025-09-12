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
    WalletTransactionService.deposit(target_wallet: @user_wallet, amount: 1000, description: 'Initial deposit')
    WalletTransactionService.withdraw(source_wallet: @user_wallet, amount: 100, description: 'ATM withdrawal')
    WalletTransactionService.transfer(source_wallet: @user_wallet, target_wallet: @team_wallet, amount: 200, description: 'Team funding')
    
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
  end

  test 'should get transaction index' do
    get api_v1_transactions_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    assert json['transactions'].is_a?(Array)
    assert json['total_count'] >= 3
  end

  test 'should filter transactions by type' do
    get api_v1_transactions_path, 
      params: { type: 'credit' },
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    # We should have at least one credit transaction from the deposit
    assert json['transactions'].length > 0
    assert json['transactions'].all? { |t| t['transaction_type'] == 'credit' }
  end

  test 'should get transaction summary' do
    get summary_api_v1_transactions_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    assert json['total_credits'].to_f > 0
    assert json['total_debits'].to_f > 0
    assert json['total_transfers'].to_f > 0
  end

  test 'should show transaction details' do
    transaction = Transaction.first
    get api_v1_transaction_path(transaction),
      headers: { 'Authorization' => "Bearer #{@token}" }
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal transaction.id, json['id']
    assert json['type'].in?(['credit', 'debit', 'transfer'])
  end
end
