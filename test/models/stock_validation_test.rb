require 'test_helper'

class StockValidationTest < ActiveSupport::TestCase
  def setup
    @user = users(:alice)
    @stock = Stock.new(name: "TEST#{rand(1000)}", user: @user)
  end

  def teardown
    # Clean up any stocks created during tests
    Stock.where(user: @user).where("name LIKE 'TEST%'").destroy_all
  end

  test "should accept valid stock symbols" do
    valid_symbols = [
      "AAPL#{rand(1000)}",
      "GOOGL#{rand(1000)}", 
      "MSFT#{rand(1000)}",
      "TSLA#{rand(1000)}",
      "NIFTY#{rand(1000)}",
      "SENSEX#{rand(1000)}",
      "BRK.A#{rand(1000)}",
      "BRK-B#{rand(1000)}",
      "S&P#{rand(1000)}",
      "NASDAQ#{rand(1000)}",
      "DOW#{rand(1000)}"
    ]

    valid_symbols.each do |symbol|
      test_stock = Stock.new(name: symbol, user: @user)
      assert test_stock.valid?, "#{symbol} should be valid but got errors: #{test_stock.errors.full_messages}"
    end
  end

  test "should reject invalid stock symbols" do
    invalid_symbols = [
      "AAP@L",      # @ symbol
      "GOO$L",      # $ symbol  
      "MSF#T",      # # symbol
      "TSL%A",      # % symbol
      "NIF*TY",     # * symbol
      "SEN(SEX)",   # parentheses
      "AAP+L",      # + symbol
      "GOO=GL",     # = symbol
      "stock/name", # / symbol
      "test\\name"  # \ symbol
    ]

    invalid_symbols.each do |symbol|
      @stock.name = symbol
      assert_not @stock.valid?, "#{symbol} should be invalid"
      assert_includes @stock.errors[:name], 'can only contain letters, numbers, spaces, &, ., and -'
    end
  end

  test "should require name presence" do
    @stock.name = nil
    assert_not @stock.valid?
    assert_includes @stock.errors[:name], "can't be blank"

    @stock.name = ""
    assert_not @stock.valid?
    assert_includes @stock.errors[:name], "can't be blank"

    @stock.name = "   "
    assert_not @stock.valid?
    assert_includes @stock.errors[:name], "can't be blank"
  end

  test "should validate name length" do
    @stock.name = ""
    assert_not @stock.valid?
    assert_includes @stock.errors[:name], "can't be blank"

    @stock.name = "a" * 21
    assert_not @stock.valid?
    assert_includes @stock.errors[:name], "is too long (maximum is 20 characters)"

    @stock.name = "VALID"
    assert @stock.valid?
  end

  test "should require unique name per user" do
    unique_name = "UNIQUE#{rand(10000)}"
    @stock.name = unique_name
    @stock.save!

    # Same user, same name - should fail
    duplicate_stock = Stock.new(name: @stock.name, user: @user)
    assert_not duplicate_stock.valid?
    assert_includes duplicate_stock.errors[:name], "has already been taken"

    # Same user, different case - should fail
    duplicate_stock.name = @stock.name.downcase
    assert_not duplicate_stock.valid?
    assert_includes duplicate_stock.errors[:name], "has already been taken"

    # Different user, same name - should pass
    other_user = users(:bob)
    other_stock = Stock.new(name: @stock.name, user: other_user)
    assert other_stock.valid?
  end

  test "should require user presence" do
    @stock.user = nil
    assert_not @stock.valid?
    assert_includes @stock.errors[:user], "must exist"
  end

  test "should normalize stock name to uppercase" do
    unique_name = "test#{rand(10000)}"
    @stock.name = "  #{unique_name}  "
    @stock.save!
    
    @stock.reload
    assert_equal unique_name.upcase, @stock.name
  end

  test "should handle special characters in normalization" do
    test_cases = {
      "  brk.a  " => "BRK.A",
      "brk-b" => "BRK-B", 
      "s&p 500" => "S&P 500",
      "  nasdaq-100  " => "NASDAQ-100"
    }

    test_cases.each do |input, expected|
      @stock.name = input
      @stock.valid? # Triggers normalization
      assert_equal expected, @stock.name
    end
  end

  test "should belong to user" do
    assert_equal @user, @stock.user
    
    # Use a unique name and save
    @stock.name = "BELONG#{rand(10000)}"
    @stock.save!
    assert_includes @user.stocks.reload, @stock
  end

  test "should have dependent wallet destruction" do
    # Use a unique name to avoid conflicts
    test_stock = Stock.new(name: "DESTROY#{rand(10000)}", user: @user)
    test_stock.save!
    
    # Verify wallet was created automatically
    assert test_stock.wallet.present?, "Wallet should be created automatically"
    wallet_id = test_stock.wallet.id
    
    assert_difference 'Wallet.count', -1 do
      test_stock.destroy
    end
    
    # Verify wallet was actually deleted
    assert_nil Wallet.find_by(id: wallet_id), "Wallet should be deleted"
  end

  test "should handle edge cases in stock symbol validation" do
    # Test minimum length
    @stock.name = "A"
    assert @stock.valid?

    # Test with numbers
    @stock.name = "BRK123"
    assert @stock.valid?

    # Test with allowed special characters
    @stock.name = "TEST.&-"
    assert @stock.valid?

    # Test with spaces
    @stock.name = "S P 500"
    assert @stock.valid?
  end

  test "should handle stock symbol case sensitivity in uniqueness" do
    unique_name = "CASE#{rand(10000)}"
    @stock.name = unique_name
    @stock.save!

    variations = ["#{unique_name.downcase}", "#{unique_name.capitalize}", "#{unique_name[0].downcase + unique_name[1..-1]}"]
    
    variations.each do |variation|
      duplicate = Stock.new(name: variation, user: @user)
      assert_not duplicate.valid?, "#{variation} should be rejected as duplicate"
    end
  end
end
