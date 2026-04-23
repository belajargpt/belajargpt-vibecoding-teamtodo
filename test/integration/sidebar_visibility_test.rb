require "test_helper"

class SidebarVisibilityTest < ActionDispatch::IntegrationTest
  test "admin sees Invite and Admin links" do
    sign_in_as users(:admin)
    get today_path

    assert_response :success
    assert_select "a[href=?]", admin_invitations_path, text: /Invite/
    assert_select "a[href=?]", admin_root_path, text: /Admin/
  end

  test "member does not see Invite or Admin links" do
    sign_in_as users(:member)
    get today_path

    assert_response :success
    assert_select "a[href=?]", admin_invitations_path, count: 0
    assert_select "a[href=?]", admin_root_path, count: 0
  end

  test "member sees Team link pointing at users roster" do
    sign_in_as users(:member)
    get today_path

    assert_response :success
    assert_select "a[href=?]", users_path, text: /Team/
  end

  test "admin does not see Team link (replaced by Admin)" do
    sign_in_as users(:admin)
    get today_path

    assert_response :success
    assert_select "a[href=?]", users_path, count: 0
  end
end
