require 'test_helper'

class TeamValidationTest < ActiveSupport::TestCase
  def setup
    @user = users(:alice)
    @team = Team.new(name: "Test Team #{rand(1000)}", user: @user)
  end

  def teardown
    # Clean up any teams created during tests
    Team.where(user: @user).where("name LIKE 'Test%'").destroy_all
  end

  test "should accept valid team names" do
    valid_names = [
      "Development Team #{rand(1000)}",
      "Marketing Dept #{rand(1000)}",
      "HR Department #{rand(1000)}",
      "IT Support #{rand(1000)}",
      "Sales Team #{rand(1000)}",
      "Product Management #{rand(1000)}",
      "QA Team #{rand(1000)}"
    ]

    valid_names.each do |name|
      test_team = Team.new(name: name, user: @user)
      assert test_team.valid?, "#{name} should be valid but got errors: #{test_team.errors.full_messages}"
    end
  end

  test "should require name presence" do
    @team.name = nil
    assert_not @team.valid?
    assert_includes @team.errors[:name], "can't be blank"

    @team.name = ""
    assert_not @team.valid?
    assert_includes @team.errors[:name], "can't be blank"

    @team.name = "   "
    assert_not @team.valid?
    assert_includes @team.errors[:name], "can't be blank"
  end

  test "should validate name length" do
    @team.name = "A"
    assert_not @team.valid?
    assert_includes @team.errors[:name], "is too short (minimum is 2 characters)"

    @team.name = "a" * 101
    assert_not @team.valid?
    assert_includes @team.errors[:name], "is too long (maximum is 100 characters)"

    @team.name = "Valid Team Name"
    assert @team.valid?
  end

  test "should require unique name per user" do
    unique_name = "Unique Team #{rand(10000)}"
    @team.name = unique_name
    @team.save!

    # Same user, same name - should fail
    duplicate_team = Team.new(name: @team.name, user: @user)
    assert_not duplicate_team.valid?
    assert_includes duplicate_team.errors[:name], "has already been taken"

    # Same user, different case - should fail
    duplicate_team.name = @team.name.upcase
    assert_not duplicate_team.valid?
    assert_includes duplicate_team.errors[:name], "has already been taken"

    # Different user, same name - should pass
    other_user = users(:bob)
    other_team = Team.new(name: @team.name, user: other_user)
    assert other_team.valid?
  end

  test "should require user presence" do
    @team.user = nil
    assert_not @team.valid?
    assert_includes @team.errors[:user], "must exist"
  end

  test "should normalize team name" do
    unique_name = "development team #{rand(10000)}"
    @team.name = "  #{unique_name}  "
    @team.save!
    
    @team.reload
    assert_equal unique_name.titleize, @team.name
  end

  test "should handle special characters in normalization" do
    rand_suffix = rand(10000)
    test_cases = {
      "  hr & payroll #{rand_suffix}  " => "Hr & Payroll #{rand_suffix}",
      "IT-support#{rand_suffix}" => "It Support#{rand_suffix}", 
      "qa.testing#{rand_suffix}" => "Qa.Testing#{rand_suffix}",
      "product_mgmt#{rand_suffix}" => "Product Mgmt#{rand_suffix}"
    }

    test_cases.each do |input, expected|
      test_team = Team.new(name: input, user: @user)
      test_team.valid? # Triggers normalization
      assert_equal expected, test_team.name
    end
  end

  test "should belong to user" do
    assert_equal @user, @team.user
    
    @team.save!
    assert_includes @user.teams, @team
  end

  test "should have dependent wallet destruction" do
    unique_team = Team.create!(name: "wallet test team #{rand(100000)}", user: @user)
    # Wallet is automatically created by after_create callback
    wallet = unique_team.wallet
    
    assert_not_nil wallet
    assert_difference 'Wallet.count', -1 do
      unique_team.destroy
    end
  end
end
