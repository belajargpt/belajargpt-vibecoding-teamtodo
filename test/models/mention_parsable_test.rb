require "test_helper"

class MentionParsableTest < ActiveSupport::TestCase
  def create_task(title, assignee: nil)
    Task.create!(title: title, creator: users(:admin), assignee: assignee || users(:admin))
  end

  test "@first_name at end of title assigns and strips" do
    task = create_task("Review copy @Rina")
    assert_equal users(:member), task.assignee
    assert_equal "Review copy", task.title
  end

  test "@first_name in middle of title assigns and strips cleanly" do
    task = create_task("Share @Rina the brief")
    assert_equal users(:member), task.assignee
    assert_equal "Share the brief", task.title
  end

  test "@first_name at start of title assigns and strips" do
    task = create_task("@Rina ship this")
    assert_equal users(:member), task.assignee
    assert_equal "ship this", task.title
  end

  test "mention is case-insensitive" do
    task = create_task("Ping @RINA")
    assert_equal users(:member), task.assignee
    assert_equal "Ping", task.title
  end

  test "first-name mention matches compound full name" do
    budi = User.create!(name: "Budi Pekerti", email_address: "b@t.com", password: "x" * 10, role: "member")
    task = Task.create!(title: "Call @Budi", creator: users(:admin), assignee: users(:admin))
    assert_equal budi, task.assignee
    assert_equal "Call", task.title
  end

  test "unknown mention leaves title intact and does not change assignee" do
    task = create_task("Ship @nobody", assignee: users(:admin))
    assert_equal users(:admin), task.assignee
    assert_equal "Ship @nobody", task.title
  end

  test "deactivated user's mention is ignored" do
    task = create_task("Task for @Andi", assignee: users(:admin))
    assert_equal users(:admin), task.assignee
    assert_equal "Task for @Andi", task.title
  end

  test "email-like strings in title are not parsed as mentions" do
    task = create_task("Email user@example.com")
    assert_equal users(:admin), task.assignee
    assert_equal "Email user@example.com", task.title
  end

  test "update also re-parses mention" do
    task = create_task("Initial")
    task.update!(title: "Edited @Rina")
    assert_equal users(:member), task.assignee
    assert_equal "Edited", task.title
  end

  test "bare @ without name is ignored" do
    task = create_task("Price was @ $10", assignee: users(:admin))
    assert_equal users(:admin), task.assignee
    assert_equal "Price was @ $10", task.title
  end

  test "first mention wins when multiple present" do
    task = create_task("@Rina or @William?")
    assert_equal users(:member), task.assignee
  end
end
