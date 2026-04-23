require "test_helper"

class TaskTest < ActiveSupport::TestCase
  test "default_scope excludes soft-deleted tasks" do
    assert_not_includes Task.all.to_a, tasks(:deleted_task)
    assert_includes Task.unscoped.all.to_a, tasks(:deleted_task)
  end

  test "open scope returns only tasks without completed_at" do
    open_tasks = Task.open
    assert_includes open_tasks, tasks(:due_today)
    assert_includes open_tasks, tasks(:someday)
    assert_not_includes open_tasks, tasks(:completed_today)
  end

  test "completed scope returns only tasks with completed_at" do
    done = Task.completed
    assert_includes done, tasks(:completed_today)
    assert_includes done, tasks(:completed_yesterday)
    assert_not_includes done, tasks(:due_today)
  end

  test "today scope includes overdue and due_today" do
    today = Task.today
    assert_includes today, tasks(:due_today)
    assert_includes today, tasks(:overdue)
    assert_not_includes today, tasks(:upcoming)
    assert_not_includes today, tasks(:someday)
  end

  test "upcoming scope includes due_on in the future" do
    upcoming = Task.upcoming
    assert_includes upcoming, tasks(:upcoming)
    assert_not_includes upcoming, tasks(:due_today)
    assert_not_includes upcoming, tasks(:someday)
  end

  test "someday scope returns tasks with nil due_on" do
    someday = Task.someday
    assert_includes someday, tasks(:someday)
    assert_not_includes someday, tasks(:due_today)
    assert_not_includes someday, tasks(:upcoming)
  end

  test "complete! sets completed_at and completed_by" do
    task = tasks(:due_today)
    freeze_time do
      task.complete!(by: users(:member))
      assert_equal Time.current, task.completed_at
      assert_equal users(:member), task.completed_by
    end
  end

  test "reopen! clears completed_at and completed_by" do
    task = tasks(:completed_today)
    task.reopen!
    assert_nil task.completed_at
    assert_nil task.completed_by
    assert task.open?
  end

  test "soft_delete! hides task from default scope" do
    task = tasks(:due_today)
    task.soft_delete!
    assert_not_includes Task.all, task
    assert_includes Task.unscoped, task
  end

  test "restore! clears deleted_at" do
    task = tasks(:deleted_task)
    task.restore!
    assert_nil task.deleted_at
    assert_includes Task.all, task.reload
  end

  test "overdue? returns true for past due_on with no completion" do
    assert tasks(:overdue).overdue?
    assert_not tasks(:due_today).overdue?
    assert_not tasks(:upcoming).overdue?
  end

  test "validates title presence" do
    task = Task.new(creator: users(:admin), assignee: users(:admin))
    assert_not task.valid?
    assert_includes task.errors[:title], "can't be blank"
  end

  test "validates title length" do
    task = Task.new(title: "A" * 256, creator: users(:admin), assignee: users(:admin))
    assert_not task.valid?
  end

  test "destroying user with assigned tasks nullifies assignee_id" do
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "x" * 10, role: "member")
    task = Task.create!(title: "Assigned to temp", creator: users(:admin), assignee: target)

    target.destroy

    task.reload
    assert_nil task.assignee_id
  end

  test "destroying user with created tasks nullifies creator_id" do
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "x" * 10, role: "member")
    task = Task.create!(title: "Created by temp", creator: target, assignee: users(:admin))

    target.destroy

    task.reload
    assert_nil task.creator_id
  end
end
