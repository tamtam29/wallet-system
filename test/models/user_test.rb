require 'test_helper'

class UserTest < ActiveSupport::TestCase
  test 'user has many teams and stocks' do
    user = User.create!(name: 'Test User', email: 'user7@example.com', password: 'password')
    team = user.teams.create!(name: 'Team E')
    stock = user.stocks.create!(name: 'Stock E')
    assert_includes user.teams, team
    assert_includes user.stocks, stock
  end

  test 'user has a wallet' do
    user = User.create!(name: 'Test User', email: 'user8@example.com', password: 'password')
    # Wallet is automatically created by after_create callback
    wallet = user.wallet
    assert_not_nil wallet
    assert_equal user, wallet.walletable
  end

  test 'user email is normalized on save' do
    user = User.create!(name: 'Test User', email: '  TEST@EXAMPLE.COM  ', password: 'password')
    assert_equal 'test@example.com', user.email
  end

  test 'user requires valid email and name' do
    user = User.new(password: 'password')
    assert_not user.valid?
    assert_includes user.errors[:email], "can't be blank"
    assert_includes user.errors[:name], "can't be blank"
  end
end
