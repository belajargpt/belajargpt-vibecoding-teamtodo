require "test_helper"

class Admin::DashboardsControllerTest < ActionDispatch::IntegrationTest
  test "admin can view dashboard" do
    sign_in_as users(:admin)
    get admin_root_path
    assert_response :success
    assert_select "h1", text: /Admin/
  end

  test "dashboard shows team stats" do
    sign_in_as users(:admin)
    get admin_root_path

    assert_match(/active/, response.body)
    assert_match(/deactivated/, response.body)
  end

  test "dashboard shows invite, task, and activity stats" do
    sign_in_as users(:admin)
    get admin_root_path

    assert_match(/Pending invites/i, response.body)
    assert_match(/Open tasks/i, response.body)
    assert_match(/Recent activity/i, response.body)
  end

  test "dashboard links to admin sub-sections" do
    sign_in_as users(:admin)
    get admin_root_path

    assert_select "a[href=?]", admin_users_path
    assert_select "a[href=?]", admin_invitations_path
    assert_select "a[href=?]", admin_audit_logs_path
    assert_select "a[href=?]", admin_deleted_tasks_path
  end

  test "member is redirected with flash" do
    sign_in_as users(:member)
    get admin_root_path
    assert_redirected_to root_path
    assert_equal "Admin only.", flash[:alert]
  end

  test "unauthenticated user is redirected to sign-in" do
    get admin_root_path
    assert_redirected_to new_session_path
  end
end
