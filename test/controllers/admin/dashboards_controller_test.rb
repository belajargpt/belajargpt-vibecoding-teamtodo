require "test_helper"

class Admin::DashboardsControllerTest < ActionDispatch::IntegrationTest
  test "admin can view dashboard" do
    sign_in_as users(:admin)
    get admin_root_path
    assert_response :success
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
