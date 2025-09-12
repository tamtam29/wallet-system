require 'test_helper'

class StockTest < ActiveSupport::TestCase
  test 'stock belongs to user' do
    user = User.create!(name: 'Test User', email: 'user3@example.com', password: 'password')
    stock = user.stocks.create!(name: 'STOCKB')
    assert_equal user, stock.user
  end

  test 'stock requires valid name and user' do
    stock = Stock.new
    assert_not stock.valid?
    assert_includes stock.errors[:name], "can't be blank"
    assert_includes stock.errors[:user], "must exist"
  end

  test 'stock name is normalized to uppercase' do
    user = User.create!(name: 'Test User', email: 'user4@example.com', password: 'password')
    stock = user.stocks.create!(name: '  aapl  ')
    assert_equal 'AAPL', stock.name
  end
end
