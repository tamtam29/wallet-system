require 'test_helper'

class BalanceReconciliationJobTest < ActiveJob::TestCase
  def setup
    @user = users(:alice)
    @wallet = @user.wallet
    @team = teams(:dev_team)
    @team_wallet = @team.wallet
    
    # Reset wallet balances to 0 for clean test state
    @wallet.update_column(:balance, 0)
    @team_wallet.update_column(:balance, 0)
    
    # Clear any existing transactions for these wallets
    Transaction.where(source_wallet: [@wallet, @team_wallet]).delete_all
    Transaction.where(target_wallet: [@wallet, @team_wallet]).delete_all
  end

  def teardown
    # Clean up transactions created during tests
    Transaction.where(source_wallet: [@wallet, @team_wallet]).delete_all
    Transaction.where(target_wallet: [@wallet, @team_wallet]).delete_all
    
    # Reset balances
    @wallet.update_column(:balance, 0) if @wallet
    @team_wallet.update_column(:balance, 0) if @team_wallet
  end

  test "reconciles single wallet when wallet_id provided" do
    # Create a transaction and corrupt the balance
    Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet
    )
    
    correct_balance = @wallet.reload.current_balance
    @wallet.update_column(:balance, 999.99)
    
    # Run the job for this specific wallet
    BalanceReconciliationJob.perform_now(@wallet.id)
    
    @wallet.reload
    assert_equal correct_balance, @wallet.current_balance
  end

  test "reconciles all wallets when no wallet_id provided" do
    # Create transactions and corrupt balances
    Transaction.create!(
      transaction_type: 'credit',
      amount: 200.00,
      target_wallet: @wallet
    )
    
    Transaction.create!(
      transaction_type: 'credit',
      amount: 300.00,
      target_wallet: @team_wallet
    )
    
    correct_user_balance = @wallet.reload.current_balance
    correct_team_balance = @team_wallet.reload.current_balance
    
    # Corrupt both balances
    @wallet.update_column(:balance, 888.88)
    @team_wallet.update_column(:balance, 777.77)
    
    # Run the job for all wallets
    assert_logs_match(/Balance reconciliation complete/) do
      BalanceReconciliationJob.perform_now
    end
    
    @wallet.reload
    @team_wallet.reload
    
    assert_equal correct_user_balance, @wallet.current_balance
    assert_equal correct_team_balance, @team_wallet.current_balance
  end

  test "job is queued correctly" do
    assert_enqueued_with(job: BalanceReconciliationJob, args: [@wallet.id]) do
      BalanceReconciliationJob.perform_later(@wallet.id)
    end
  end

  test "job handles non-existent wallet gracefully" do
    non_existent_id = 99999
    
    # Should not raise an exception, should log error instead
    assert_logs_match(/Wallet not found/) do
      BalanceReconciliationJob.perform_now(non_existent_id)
    end
  end

  test "job logs warnings for incorrect balances" do
    Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet
    )
    
    @wallet.reload
    @wallet.update_column(:balance, 999.99)
    
    # Capture logs
    assert_logs_match(/Balance mismatch corrected for wallet #{@wallet.id}/) do
      BalanceReconciliationJob.perform_now(@wallet.id)
    end
  end

  test "job handles batch processing efficiently" do
    # Create multiple wallets with incorrect balances
    wallets = []
    5.times do |i|
      user = User.create!(name: "User #{i}", email: "user#{i}@test.com", password: "password")
      wallet = user.wallet
      Transaction.create!(transaction_type: 'credit', amount: 100.00, target_wallet: wallet)
      wallet.update_column(:balance, 999.99) # Corrupt balance
      wallets << wallet
    end

    assert_logs_match(/Balance reconciliation complete/) do
      BalanceReconciliationJob.perform_now
    end

    # Verify all wallets were corrected
    wallets.each do |wallet|
      wallet.reload
      assert_equal 100.00, wallet.current_balance
    end
  end

  test "job handles database transaction errors gracefully" do
    Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet
    )
    
    @wallet.reload
    @wallet.update_column(:balance, 999.99)
    
    # Create a stubbed wallet that will raise an error on save!
    stubbed_wallet = @wallet.dup
    stubbed_wallet.id = @wallet.id
    stubbed_wallet.stubs(:save!).raises(ActiveRecord::StatementInvalid.new("Database error"))
    
    # Stub Wallet.find to return our stubbed wallet
    Wallet.stubs(:find).with(@wallet.id).returns(stubbed_wallet)
    
    assert_raises(ActiveRecord::StatementInvalid) do
      BalanceReconciliationJob.perform_now(@wallet.id)
    end
  end

  private

  def assert_logs_match(pattern)
    original_logger = Rails.logger
    log_output = StringIO.new
    Rails.logger = Logger.new(log_output)
    
    yield
    
    assert_match pattern, log_output.string
  ensure
    Rails.logger = original_logger
  end
end
