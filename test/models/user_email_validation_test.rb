require 'test_helper'

class UserEmailValidationTest < ActiveSupport::TestCase
  def setup
    @user = User.new(name: "Test User", email: "test@example.com", password: "password")
  end

  test "should accept valid email addresses" do
    valid_emails = %w[
      user@example.com
      test.email@domain.co.uk
      user+tag@example.org
      firstname.lastname@company.com
      user123@test-domain.com
      simple@domain.co
    ]

    valid_emails.each do |email|
      @user.email = email
      assert @user.valid?, "#{email} should be valid"
    end
  end

  test "should reject invalid email addresses" do
    invalid_emails = %w[
      plainaddress
      @missingdomain.com
      missing@.com
      missing@domain
      spaces@domain .com
      double@@domain.com
      user@
      @domain.com
      user..double.dot@domain.com
      user@domain..com
    ]

    invalid_emails.each do |email|
      @user.email = email
      assert_not @user.valid?, "#{email} should be invalid"
      assert_includes @user.errors[:email], 'must be a valid email address'
    end
  end

  test "should require email presence" do
    @user.email = nil
    assert_not @user.valid?
    assert_includes @user.errors[:email], "can't be blank"

    @user.email = ""
    assert_not @user.valid?
    assert_includes @user.errors[:email], "can't be blank"

    @user.email = "   "
    assert_not @user.valid?
    assert_includes @user.errors[:email], "can't be blank"
  end

  test "should require unique email addresses" do
    # Create first user
    @user.save!

    # Try to create second user with same email
    duplicate_user = User.new(name: "Another User", email: @user.email, password: "password")
    assert_not duplicate_user.valid?
    assert_includes duplicate_user.errors[:email], "has already been taken"
  end

  test "should enforce case insensitive email uniqueness" do
    @user.email = "Test@Example.COM"
    @user.save!

    # Try different case variations
    duplicate_emails = ["test@example.com", "TEST@EXAMPLE.COM", "Test@EXAMPLE.com"]
    
    duplicate_emails.each do |email|
      duplicate_user = User.new(name: "Another User", email: email, password: "password")
      assert_not duplicate_user.valid?, "#{email} should be rejected as duplicate"
      assert_includes duplicate_user.errors[:email], "has already been taken"
    end
  end

  test "should normalize email before saving" do
    @user.email = "  Test@Example.COM  "
    @user.save!
    
    @user.reload
    assert_equal "test@example.com", @user.email
  end

  test "should require name presence" do
    @user.name = nil
    assert_not @user.valid?
    assert_includes @user.errors[:name], "can't be blank"

    @user.name = ""
    assert_not @user.valid?
    assert_includes @user.errors[:name], "can't be blank"
  end

  test "should validate name length" do
    @user.name = "a"
    assert_not @user.valid?
    assert_includes @user.errors[:name], "is too short (minimum is 2 characters)"

    @user.name = "a" * 101
    assert_not @user.valid?
    assert_includes @user.errors[:name], "is too long (maximum is 100 characters)"

    @user.name = "Valid Name"
    assert @user.valid?
  end

  test "should handle edge cases in email normalization" do
    # Test with only spaces
    @user.email = "   "
    assert_not @user.valid?

    # Test with tabs and newlines
    @user.email = "\ttest@example.com\n"
    @user.valid? # This will trigger normalization
    assert_equal "test@example.com", @user.email
  end

  test "should not normalize invalid emails incorrectly" do
    @user.email = "  INVALID_EMAIL  "
    assert_not @user.valid?
    # Should still normalize even if invalid
    assert_equal "invalid_email", @user.email
  end
end
