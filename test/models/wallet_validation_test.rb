require 'test_helper'

class WalletValidationTest < ActiveSupport::TestCase
  def setup
    @user = users(:alice)
    @wallet = @user.wallet
  end

  test "wallet validates presence of walletable" do
    wallet = Wallet.new(balance: 100.00)
    assert_not wallet.valid?
    assert_includes wallet.errors[:walletable], "can't be blank"
  end

  test "wallet validates balance is not negative" do
    wallet = Wallet.new(walletable: @user, balance: -10.00)
    assert_not wallet.valid?
    assert_includes wallet.errors[:balance], "must be greater than or equal to 0"
  end

  test "wallet sets default balance on creation" do
    user = User.create!(name: "Test User", email: "test@example.com", password: "password")
    # User automatically creates a wallet via after_create callback
    wallet = user.wallet
    assert_equal 0, wallet.balance
  end

  test "update_balance! goes through validations" do
    @wallet.update!(balance: 100.00)
    
    # This should work
    @wallet.update_balance!(50.00)
    assert_equal 150.00, @wallet.reload.balance
    
    # This should fail validation (negative balance)
    assert_raises(ActiveRecord::RecordInvalid) do
      @wallet.update_balance!(-200.00)
    end
    
    # Balance should remain unchanged
    assert_equal 150.00, @wallet.reload.balance
  end

  test "wallet balance validation prevents negative balances" do
    @wallet.update!(balance: 50.00)
    
    # Try to create a transaction that would make balance negative
    transaction = Transaction.new(
      transaction_type: 'debit',
      amount: 100.00,
      source_wallet: @wallet
    )
    
    assert_not transaction.valid?
    assert_includes transaction.errors[:base], 'Insufficient balance in source wallet'
  end

  test "transaction validation prevents same wallet transfers" do
    transaction = Transaction.new(
      transaction_type: 'transfer',
      amount: 50.00,
      source_wallet: @wallet,
      target_wallet: @wallet
    )
    
    assert_not transaction.valid?
    assert_includes transaction.errors[:base], 'Source and target wallet cannot be the same'
  end

  test "transaction validates description length" do
    long_description = "a" * 256
    transaction = Transaction.new(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet,
      description: long_description
    )
    
    assert_not transaction.valid?
    assert_includes transaction.errors[:description], "is too long (maximum is 255 characters)"
  end

  test "transaction creation properly updates balances through validations" do
    initial_balance = @wallet.current_balance
    
    # Create a valid transaction
    transaction = Transaction.create!(
      transaction_type: 'credit',
      amount: 100.00,
      target_wallet: @wallet,
      description: "Test deposit"
    )
    
    @wallet.reload
    assert_equal initial_balance + 100.00, @wallet.current_balance
    assert transaction.persisted?
  end

  test "failed wallet update rolls back transaction creation" do
    # Mock wallet update to fail using Mocha syntax
    @wallet.stubs(:update_balance!).raises(ActiveRecord::RecordInvalid.new(@wallet))
    
    assert_raises(ActiveRecord::RecordInvalid) do
      Transaction.create!(
        transaction_type: 'credit',
        amount: 100.00,
        target_wallet: @wallet
      )
    end
    
    # Transaction should not be created if wallet update fails
    assert_equal 0, Transaction.where(target_wallet: @wallet).count
  end

  test "wallet update uses proper model methods not raw SQL" do
    original_balance = @wallet.current_balance
    
    # Verify that update_balance! triggers validations
    @wallet.define_singleton_method(:save!) do
      @validation_called = true
      super()
    end
    
    @wallet.update_balance!(50.00)
    
    assert @wallet.instance_variable_get(:@validation_called), "save! should have been called"
    assert_equal original_balance + 50.00, @wallet.reload.balance
  end
end
