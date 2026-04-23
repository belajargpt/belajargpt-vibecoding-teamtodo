require "test_helper"

class TaskLifecycleTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:admin)
  end

  test "creating a task records a 'created' activity" do
    assert_difference -> { TaskActivity.count }, 1 do
      post tasks_path, params: { task: { title: "Fresh task" } }
    end
    task = Task.unscoped.order(:id).last
    activity = task.activities.last
    assert_equal "created",      activity.action
    assert_equal users(:admin),  activity.actor
  end

  test "editing title records 'edited' with changeset" do
    task = tasks(:due_today)
    original_title = task.title

    patch task_path(task), params: { task: { title: "New title" } }

    activity = task.activities.newest_first.first
    assert_equal "edited", activity.action
    assert_equal [ original_title, "New title" ], activity.changeset["title"]
  end

  test "editing multiple fields records one edited activity with combined changeset" do
    task = tasks(:due_today)

    patch task_path(task), params: { task: { title: "Changed", notes: "Added notes" } }

    activity = task.activities.newest_first.first
    assert_equal "edited", activity.action
    assert activity.changeset.key?("title")
    assert activity.changeset.key?("notes")
  end

  test "reassigning (only) records 'reassigned'" do
    task = tasks(:due_today)

    patch task_path(task), params: { task: { assignee_id: users(:member).id, title: task.title, notes: task.notes } }

    activity = task.activities.newest_first.first
    assert_equal "reassigned", activity.action
  end

  test "completing records 'completed'" do
    task = tasks(:due_today)
    patch complete_task_path(task)
    activity = task.activities.newest_first.first
    assert_equal "completed", activity.action
  end

  test "reopening records 'reopened'" do
    task = tasks(:completed_today)
    patch reopen_task_path(task)
    activity = task.activities.newest_first.first
    assert_equal "reopened", activity.action
  end

  test "deleting records 'deleted'" do
    task = tasks(:due_today)
    delete task_path(task)
    activity = task.activities.newest_first.first
    assert_equal "deleted", activity.action
  end

  test "no-op update records no activity" do
    task = tasks(:due_today)

    assert_no_difference -> { TaskActivity.count } do
      patch task_path(task), params: { task: { title: task.title, notes: task.notes.to_s, due_on: task.due_on&.to_s } }
    end
  end

  test "activity timeline renders on task edit page" do
    task = tasks(:due_today)

    get edit_task_path(task)
    assert_response :success
    assert_select "h3", text: /Activity/i
    assert_select "li", minimum: 1
  end

  test "activity timeline shows actor names" do
    task = tasks(:due_today)

    get edit_task_path(task)
    assert_select "li", text: /William/
  end

  test "full cycle creates expected activity sequence" do
    post tasks_path, params: { task: { title: "Lifecycle" } }
    task = Task.unscoped.order(:id).last

    patch task_path(task), params: { task: { title: "Lifecycle v2" } }
    patch task_path(task), params: { task: { assignee_id: users(:member).id, title: "Lifecycle v2", notes: "" } }
    patch complete_task_path(task)
    patch reopen_task_path(task)
    delete task_path(task)

    actions = task.activities.chronological.pluck(:action)
    assert_equal %w[ created edited reassigned completed reopened deleted ], actions
  end
end
