require "test_helper"

class TaskActivitiesHelperTest < ActionView::TestCase
  test "created activity describes the creator" do
    activity = TaskActivity.create!(task: tasks(:due_today), actor: users(:admin), action: "created")
    assert_equal "William created this task", describe_activity(activity)
  end

  test "edited activity lists changed fields" do
    activity = TaskActivity.create!(
      task: tasks(:due_today),
      actor: users(:admin),
      action: "edited",
      changeset: { "title" => [ "old", "new" ], "notes" => [ nil, "n" ] }
    )
    description = describe_activity(activity)
    assert_match "William edited the task", description
    assert_match "title", description
    assert_match "notes", description
  end

  test "completed activity" do
    activity = TaskActivity.create!(task: tasks(:due_today), actor: users(:member), action: "completed")
    assert_equal "Rina completed it", describe_activity(activity)
  end

  test "reassigned activity includes new assignee name" do
    activity = TaskActivity.create!(
      task: tasks(:due_today),
      actor: users(:admin),
      action: "reassigned",
      changeset: { "assignee_id" => [ users(:admin).id, users(:member).id ] }
    )
    assert_equal "William reassigned to Rina", describe_activity(activity)
  end

  test "activity with nil actor shows 'A removed user'" do
    activity = TaskActivity.create!(task: tasks(:due_today), actor: nil, action: "created")
    assert_equal "A removed user created this task", describe_activity(activity)
  end

  test "deleted activity" do
    activity = TaskActivity.create!(task: tasks(:due_today), actor: users(:admin), action: "deleted")
    assert_equal "William deleted it", describe_activity(activity)
  end
end
