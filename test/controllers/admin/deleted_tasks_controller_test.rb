require "test_helper"

class Admin::DeletedTasksControllerTest < ActionDispatch::IntegrationTest
  test "admin sees deleted tasks list" do
    Current.session = users(:admin).sessions.create!
    tasks(:due_today).soft_delete!

    sign_in_as users(:admin)
    get admin_deleted_tasks_path
    assert_response :success
    assert_match(/#{tasks(:due_today).title}/, response.body)
  end

  test "admin can restore a deleted task" do
    Current.session = users(:admin).sessions.create!
    task = tasks(:due_today)
    task.soft_delete!
    assert task.reload.deleted?

    sign_in_as users(:admin)
    post restore_admin_deleted_task_path(task)

    assert_redirected_to admin_deleted_tasks_path
    assert_not task.reload.deleted?
  end

  test "restore records a restored activity" do
    Current.session = users(:admin).sessions.create!
    task = tasks(:due_today)
    task.soft_delete!

    sign_in_as users(:admin)
    assert_difference -> { TaskActivity.where(action: "restored").count }, 1 do
      post restore_admin_deleted_task_path(task)
    end
  end

  test "member cannot view deleted tasks list" do
    sign_in_as users(:member)
    get admin_deleted_tasks_path
    assert_redirected_to root_path
    assert_equal "Admin only.", flash[:alert]
  end

  test "member cannot restore" do
    Current.session = users(:admin).sessions.create!
    task = tasks(:due_today)
    task.soft_delete!

    sign_in_as users(:member)
    post restore_admin_deleted_task_path(task)
    assert_redirected_to root_path
    assert task.reload.deleted?
  end

  test "empty state shown when no deleted tasks" do
    Task.unscoped.where.not(deleted_at: nil).destroy_all

    sign_in_as users(:admin)
    get admin_deleted_tasks_path
    assert_response :success
    assert_match(/Nothing to restore/, response.body)
  end

  test "restoring non-deleted task is idempotent" do
    sign_in_as users(:admin)
    task = tasks(:due_today)
    assert_not task.deleted?

    post restore_admin_deleted_task_path(task)
    assert_redirected_to admin_deleted_tasks_path
    assert_not task.reload.deleted?
  end

  test "restoring nonexistent task returns 404" do
    sign_in_as users(:admin)
    post restore_admin_deleted_task_path(999_999)
    assert_response :not_found
  end
end
