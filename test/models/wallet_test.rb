require 'test_helper'

class WalletTest < ActiveSupport::TestCase
  test 'balance calculation' do
    user = User.create!(name: 'Test User', email: 'user@example.com', password: 'password')
    wallet = user.wallet # User auto-creates wallet via after_create callback
    WalletTransactionService.deposit(target_wallet: wallet, amount: 100)
    WalletTransactionService.withdraw(source_wallet: wallet, amount: 40)
    assert_equal 60, wallet.balance.to_f
  end
end
