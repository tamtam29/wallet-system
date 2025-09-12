require 'test_helper'

class WalletBalanceCachingTest < ActiveSupport::TestCase
  def setup
    @user = users(:alice)
    @team = teams(:dev_team)
    @wallet = @user.wallet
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

  test "wallet balance starts at zero" do
    wallet = User.create!(name: "Test User", email: "test@example.com", password: "password").wallet
    assert_equal 0, wallet.current_balance
    assert_equal 0, wallet.calculated_balance
  end

  test "balance is updated when deposit is made" do
    initial_balance = @wallet.current_balance
    
    Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet
    )
    
    @wallet.reload
    assert_equal initial_balance + 100.00, @wallet.current_balance
    assert_equal @wallet.current_balance, @wallet.calculated_balance
  end

  test "balance is updated when withdrawal is made" do
    # First deposit some money
    Transaction.create!(
      transaction_type: 'credit',
      amount: 200.00,
      target_wallet: @wallet
    )
    
    initial_balance = @wallet.reload.current_balance
    
    # Then withdraw
    Transaction.create!(
      transaction_type: 'debit',
      amount: 50.00,
      source_wallet: @wallet
    )
    
    @wallet.reload
    assert_equal initial_balance - 50.00, @wallet.current_balance
    assert_equal @wallet.current_balance, @wallet.calculated_balance
  end

  test "balance is updated for both wallets in transfer" do
    # Setup initial balances
    Transaction.create!(
      transaction_type: 'credit',
      amount: 500.00,
      target_wallet: @wallet
    )
    
    source_balance = @wallet.reload.current_balance
    target_balance = @team_wallet.reload.current_balance
    
    # Transfer money
    Transaction.create!(
      transaction_type: 'transfer',
      amount: 150.00,
      source_wallet: @wallet,
      target_wallet: @team_wallet
    )
    
    @wallet.reload
    @team_wallet.reload
    
    assert_equal source_balance - 150.00, @wallet.current_balance
    assert_equal target_balance + 150.00, @team_wallet.current_balance
    assert_equal @wallet.current_balance, @wallet.calculated_balance
    assert_equal @team_wallet.current_balance, @team_wallet.calculated_balance
  end

  test "balance_correct? returns true when balances match" do
    Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet
    )
    
    @wallet.reload
    assert @wallet.balance_correct?
  end

  test "balance_correct? returns false when balances don't match" do
    Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet
    )
    
    # Manually corrupt the cached balance
    @wallet.update_column(:balance, 999.99)
    
    assert_not @wallet.balance_correct?
  end

  test "recalculate_balance! fixes incorrect balance" do
    Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet
    )
    
    correct_balance = @wallet.reload.current_balance
    
    # Corrupt the balance
    @wallet.update_column(:balance, 999.99)
    assert_not @wallet.balance_correct?
    
    # Fix it
    @wallet.recalculate_balance!
    assert_equal correct_balance, @wallet.current_balance
    assert @wallet.balance_correct?
  end

  test "complex transaction sequence maintains correct balance" do
    transactions = [
      { type: 'credit', amount: 1000.00, target: @wallet },
      { type: 'debit', amount: 200.00, source: @wallet },
      { type: 'transfer', amount: 300.00, source: @wallet, target: @team_wallet },
      { type: 'credit', amount: 150.00, target: @wallet },
      { type: 'transfer', amount: 100.00, source: @team_wallet, target: @wallet }
    ]
    
    expected_user_balance = 0
    expected_team_balance = 0
    
    transactions.each do |tx|
      case tx[:type]
      when 'credit'
        Transaction.create!(
          transaction_type: tx[:type],
          amount: tx[:amount],
          target_wallet: tx[:target]
        )
        if tx[:target] == @wallet
          expected_user_balance += tx[:amount]
        else
          expected_team_balance += tx[:amount]
        end
      when 'debit'
        Transaction.create!(
          transaction_type: tx[:type],
          amount: tx[:amount],
          source_wallet: tx[:source]
        )
        if tx[:source] == @wallet
          expected_user_balance -= tx[:amount]
        else
          expected_team_balance -= tx[:amount]
        end
      when 'transfer'
        Transaction.create!(
          transaction_type: tx[:type],
          amount: tx[:amount],
          source_wallet: tx[:source],
          target_wallet: tx[:target]
        )
        if tx[:source] == @wallet
          expected_user_balance -= tx[:amount]
        else
          expected_team_balance -= tx[:amount]
        end
        if tx[:target] == @wallet
          expected_user_balance += tx[:amount]
        else
          expected_team_balance += tx[:amount]
        end
      end
    end
    
    @wallet.reload
    @team_wallet.reload
    
    assert_equal expected_user_balance, @wallet.current_balance
    assert_equal expected_team_balance, @team_wallet.current_balance
    assert @wallet.balance_correct?
    assert @team_wallet.balance_correct?
  end

  test "balance calculations are consistent across multiple reads" do
    Transaction.create!(
      transaction_type: 'credit',
      amount: 250.00,
      target_wallet: @wallet
    )
    
    @wallet.reload
    
    # Call calculated_balance multiple times - should be consistent
    calculated1 = @wallet.calculated_balance
    calculated2 = @wallet.calculated_balance
    calculated3 = @wallet.calculated_balance
    
    assert_equal calculated1, calculated2
    assert_equal calculated2, calculated3
    assert_equal @wallet.current_balance, calculated1
  end

  test "concurrent transactions maintain balance integrity" do
    # Simulate concurrent deposits
    threads = []
    5.times do |i|
      threads << Thread.new do
        Transaction.create!(
          transaction_type: 'credit',
          amount: 100.00,
          target_wallet: @wallet
        )
      end
    end
    
    threads.each(&:join)
    
    @wallet.reload
    assert_equal 500.00, @wallet.current_balance
    assert @wallet.balance_correct?
  end
end
