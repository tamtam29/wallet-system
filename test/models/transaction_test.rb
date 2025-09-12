require 'test_helper'

class TransactionTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(name: 'Test User', email: 'user@example.com', password: 'password')
    @wallet = @user.wallet # User auto-creates wallet via after_create callback
  end

  test 'validates presence of amount' do
    transaction = Transaction.new
    assert_not transaction.valid?
    assert_includes transaction.errors[:amount], "can't be blank"
  end

  test 'validates sufficient balance for withdraw' do
    # First add some money to the wallet via credit transaction
    Transaction.create!(transaction_type: 'credit', target_wallet: @wallet, amount: 50)
    
    # Try to withdraw more than available
    transaction = Transaction.new(transaction_type: 'debit', source_wallet: @wallet, amount: 100)
    assert_not transaction.valid?
    assert_includes transaction.errors[:base], 'Insufficient balance in source wallet'
  end

  test 'credit transaction validation' do
    # Valid credit: source_wallet = nil, target_wallet = present
    transaction = Transaction.new(transaction_type: 'credit', target_wallet: @wallet, amount: 100)
    assert transaction.valid?
    assert transaction.credit?
    assert_not transaction.debit?
    assert_not transaction.transfer?
  end

  test 'debit transaction validation' do
    # First deposit some money
    Transaction.create!(transaction_type: 'credit', target_wallet: @wallet, amount: 200)
    
    # Valid debit: source_wallet = present, target_wallet = nil
    transaction = Transaction.new(transaction_type: 'debit', source_wallet: @wallet, amount: 50)
    assert transaction.valid?
    assert transaction.debit?
    assert_not transaction.credit?
    assert_not transaction.transfer?
  end

  test 'transfer transaction validation' do
    user2 = User.create!(name: 'Test User 2', email: 'user2@example.com', password: 'password')
    wallet2 = user2.wallet # User auto-creates wallet
    
    # First deposit some money
    Transaction.create!(transaction_type: 'credit', target_wallet: @wallet, amount: 200)
    
    # Valid transfer: both wallets present
    transaction = Transaction.new(transaction_type: 'transfer', source_wallet: @wallet, target_wallet: wallet2, amount: 50)
    assert transaction.valid?
    assert transaction.transfer?
    assert_not transaction.credit?
    assert_not transaction.debit?
  end

  test 'invalid transaction with both wallets nil' do
    transaction = Transaction.new(transaction_type: 'credit', amount: 100)
    assert_not transaction.valid?
    assert_includes transaction.errors[:target_wallet], 'must be present for credit transactions'
  end

  test 'invalid transfer with same source and target wallet' do
    transaction = Transaction.new(transaction_type: 'transfer', source_wallet: @wallet, target_wallet: @wallet, amount: 50)
    assert_not transaction.valid?
    assert_includes transaction.errors[:base], 'Source and target wallet cannot be the same'
  end
end
