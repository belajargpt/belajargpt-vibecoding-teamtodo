require "test_helper"

class DeletedTaskRestoreTest < ActionDispatch::IntegrationTest
  test "admin deletes task, admin restores, task returns to lists" do
    sign_in_as users(:admin)
    task = tasks(:overdue)

    delete task_path(task)
    assert task.reload.deleted?

    post restore_admin_deleted_task_path(task)
    assert_not task.reload.deleted?

    get today_path(filter: "everyone")
    assert_response :success
    assert_match(/#{task.title}/, response.body)
  end

  test "activity trail records delete then restore" do
    sign_in_as users(:admin)
    task = tasks(:due_today)

    assert_difference -> { task.activities.where(action: "deleted").count }, 1 do
      delete task_path(task)
    end

    assert_difference -> { task.activities.where(action: "restored").count }, 1 do
      post restore_admin_deleted_task_path(task)
    end
  end

  test "member cannot delete task" do
    sign_in_as users(:member)
    task = tasks(:due_today)

    delete task_path(task)

    assert_redirected_to root_path
    assert_equal "Admin only.", flash[:alert]
    assert_not task.reload.deleted?
  end
end
