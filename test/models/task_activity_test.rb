require "test_helper"

class TaskActivityTest < ActiveSupport::TestCase
  test "requires action in ACTIONS list" do
    activity = TaskActivity.new(task: tasks(:due_today), actor: users(:admin), action: "hacked")
    assert_not activity.valid?
    assert_includes activity.errors[:action], "is not included in the list"
  end

  test "accepts valid actions" do
    TaskActivity::ACTIONS.each do |action|
      activity = TaskActivity.new(task: tasks(:due_today), actor: users(:admin), action: action)
      assert activity.valid?, "#{action} should be valid"
    end
  end

  test "update is blocked (append-only)" do
    activity = task_activities(:due_today_created)
    assert_raises(ActiveRecord::ReadOnlyRecord) do
      activity.update(action: "edited")
    end
  end

  test "deleting task cascades destroy of activities" do
    task = tasks(:due_today)
    assert task.activities.count > 0

    assert_difference -> { TaskActivity.count }, -task.activities.count do
      task.destroy
    end
  end

  test "destroying actor nullifies actor_id on activities" do
    # Create a new user so the actor can be hard-deleted without FK issues
    actor = User.create!(name: "Temp Actor", email_address: "ta@t.com", password: "x" * 10, role: "member")
    activity = TaskActivity.create!(task: tasks(:due_today), actor: actor, action: "edited")

    actor.destroy

    activity.reload
    assert_nil activity.actor_id
  end

  test "changeset stores hash of attribute diffs" do
    activity = task_activities(:due_today_edited)
    assert_equal [ "Review docs", "Review onboarding copy" ], activity.changeset["title"]
  end

  test "newest_first scope orders descending by created_at" do
    activities = TaskActivity.where(task: tasks(:due_today)).newest_first
    assert_operator activities.first.created_at, :>, activities.last.created_at
  end
end
