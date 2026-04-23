require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "admin? returns true only for role admin" do
    assert users(:admin).admin?
    assert_not users(:member).admin?
  end

  test "active scope excludes deactivated users" do
    active = User.active
    assert_includes active, users(:admin)
    assert_includes active, users(:member)
    assert_not_includes active, users(:deactivated)
  end

  test "deactivated scope returns only deactivated users" do
    deactivated = User.deactivated
    assert_includes deactivated, users(:deactivated)
    assert_not_includes deactivated, users(:admin)
  end

  test "deactivate! sets deactivated_at" do
    user = users(:member)
    freeze_time do
      user.deactivate!
      assert_equal Time.current, user.deactivated_at
    end
    assert user.deactivated?
  end

  test "reactivate! clears deactivated_at" do
    user = users(:deactivated)
    user.reactivate!
    assert_nil user.deactivated_at
    assert_not user.deactivated?
  end

  test "validates role inclusion" do
    user = User.new(email_address: "x@y.com", password: "secret", name: "X", role: "hacker")
    assert_not user.valid?
    assert_includes user.errors[:role], "is not included in the list"
  end

  test "validates name presence" do
    user = User.new(email_address: "x@y.com", password: "secret", name: "", role: "member")
    assert_not user.valid?
    assert_includes user.errors[:name], "can't be blank"
  end

  test "validates name length max 100" do
    user = User.new(email_address: "x@y.com", password: "secret", name: "A" * 101, role: "member")
    assert_not user.valid?
    assert_includes user.errors[:name], "is too long (maximum is 100 characters)"
  end
end
