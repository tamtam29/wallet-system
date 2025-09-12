require 'test_helper'

class WalletTransactionServiceTest < ActiveSupport::TestCase
  test 'deposit increases wallet balance' do
    user = User.create!(name: 'Test User', email: 'user3@example.com', password: 'password')
    wallet = user.wallet # User auto-creates wallet via after_create callback
    WalletTransactionService.deposit(target_wallet: wallet, amount: 200)
    wallet.reload
    assert_equal 200, wallet.balance.to_f
  end

  test 'withdraw decreases wallet balance' do
    user = User.create!(name: 'Test User', email: 'user4@example.com', password: 'password')
    wallet = user.wallet # User auto-creates wallet via after_create callback
    WalletTransactionService.deposit(target_wallet: wallet, amount: 200)
    WalletTransactionService.withdraw(source_wallet: wallet, amount: 50)
    wallet.reload
    assert_equal 150, wallet.balance.to_f
  end

  test 'transfer moves money between wallets' do
    user1 = User.create!(name: 'Test User 1', email: 'user5@example.com', password: 'password')
    user2 = User.create!(name: 'Test User 2', email: 'user6@example.com', password: 'password')
    wallet1 = user1.wallet # User auto-creates wallet via after_create callback
    wallet2 = user2.wallet # User auto-creates wallet via after_create callback
    WalletTransactionService.deposit(target_wallet: wallet1, amount: 100)
    WalletTransactionService.transfer(source_wallet: wallet1, target_wallet: wallet2, amount: 60)
    wallet1.reload
    wallet2.reload
    assert_equal 40, wallet1.balance.to_f
    assert_equal 60, wallet2.balance.to_f
  end
end
