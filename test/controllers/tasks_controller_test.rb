require "test_helper"

class TasksControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:admin)
  end

  test "create sets creator and assignee defaults to current user" do
    assert_difference -> { Task.count }, 1 do
      post tasks_path, params: { task: { title: "New task" } }
    end

    task = Task.unscoped.order(:id).last
    assert_equal users(:admin), task.creator
    assert_equal users(:admin), task.assignee
  end

  test "create honors explicit assignee_id" do
    post tasks_path, params: { task: { title: "Assigned", assignee_id: users(:member).id } }
    task = Task.unscoped.order(:id).last
    assert_equal users(:admin), task.creator
    assert_equal users(:member), task.assignee
  end

  test "create rejects missing title" do
    assert_no_difference -> { Task.count } do
      post tasks_path, params: { task: { title: "" } }
    end
    assert_response :unprocessable_entity
  end

  test "update edits attributes" do
    task = tasks(:due_today)
    patch task_path(task), params: { task: { title: "Updated title" } }

    task.reload
    assert_equal "Updated title", task.title
  end

  test "destroy soft-deletes without removing the row" do
    task = tasks(:due_today)

    assert_no_difference -> { Task.unscoped.count } do
      delete task_path(task)
    end

    task.reload
    assert task.deleted?
  end

  test "complete sets completed_at and completed_by" do
    task = tasks(:due_today)
    patch complete_task_path(task)

    task.reload
    assert task.completed?
    assert_equal users(:admin), task.completed_by
  end

  test "reopen clears completion" do
    task = tasks(:completed_today)
    patch reopen_task_path(task)

    task.reload
    assert task.open?
    assert_nil task.completed_by
  end

  test "unauthenticated requests redirect to login" do
    sign_out
    post tasks_path, params: { task: { title: "X" } }
    assert_redirected_to new_session_path
  end

  test "turbo_stream create responds with stream format" do
    post tasks_path,
      params: { task: { title: "Stream task" } },
      headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
  end
end
