require "test_helper"

class DeletedTaskRestoreTest < ActionDispatch::IntegrationTest
  test "member deletes task, admin restores, task returns to lists" do
    sign_in_as users(:member)
    task = tasks(:overdue)

    delete task_path(task)
    assert task.reload.deleted?

    sign_out
    sign_in_as users(:admin)

    post restore_admin_deleted_task_path(task)
    assert_not task.reload.deleted?

    get today_path(filter: "everyone")
    assert_response :success
    assert_match(/#{task.title}/, response.body)
  end

  test "activity trail records delete then restore" do
    sign_in_as users(:member)
    task = tasks(:due_today)

    assert_difference -> { task.activities.where(action: "deleted").count }, 1 do
      delete task_path(task)
    end

    sign_out
    sign_in_as users(:admin)

    assert_difference -> { task.activities.where(action: "restored").count }, 1 do
      post restore_admin_deleted_task_path(task)
    end
  end
end
