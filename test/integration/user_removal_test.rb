require "test_helper"

class UserRemovalTest < ActionDispatch::IntegrationTest
  test "member cannot deactivate another member" do
    sign_in_as users(:member)
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "secret", role: "member")

    patch deactivate_user_path(target)

    assert_redirected_to root_path
    assert_equal "Admin only.", flash[:alert]
    target.reload
    assert_not target.deactivated?
  end

  test "admin can deactivate another member via admin namespace" do
    sign_in_as users(:admin)
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "secret", role: "member")

    patch deactivate_admin_user_path(target)

    assert_redirected_to admin_users_path
    target.reload
    assert target.deactivated?
  end

  test "admin can reactivate a deactivated user" do
    sign_in_as users(:admin)
    target = users(:deactivated)

    patch reactivate_admin_user_path(target)

    assert_redirected_to admin_users_path
    target.reload
    assert_not target.deactivated?
  end

  test "member cannot reactivate via admin namespace" do
    sign_in_as users(:member)

    patch reactivate_admin_user_path(users(:deactivated))

    assert_redirected_to root_path
    assert_equal "Admin only.", flash[:alert]
    users(:deactivated).reload
    assert users(:deactivated).deactivated?
  end

  test "member deactivating themselves signs out" do
    sign_in_as users(:member)

    patch deactivate_user_path(users(:member))

    assert_redirected_to new_session_path
    follow_redirect!
    assert_response :success
    users(:member).reload
    assert users(:member).deactivated?
  end

  test "admin can hard-delete a member via admin namespace; tasks/invitations nullify" do
    sign_in_as users(:admin)
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "secret", role: "member")
    invite = Invitation.create!(invited_by: target)

    assert_difference -> { User.count }, -1 do
      delete admin_user_path(target)
    end

    assert_redirected_to admin_users_path
    invite.reload
    assert_nil invite.invited_by_id
  end

  test "member cannot hard-delete via admin namespace" do
    sign_in_as users(:member)
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "secret", role: "member")

    assert_no_difference -> { User.count } do
      delete admin_user_path(target)
    end

    assert_redirected_to root_path
    assert_equal "Admin only.", flash[:alert]
  end

  test "cannot deactivate the last active admin" do
    sign_in_as users(:admin)
    assert_equal 1, User.active.admins.count

    patch deactivate_admin_user_path(users(:admin))

    assert_redirected_to admin_users_path
    assert_match(/last active admin/i, flash[:alert])
    users(:admin).reload
    assert_not users(:admin).deactivated?
  end

  test "cannot hard-delete the last active admin" do
    sign_in_as users(:admin)

    assert_no_difference -> { User.count } do
      delete admin_user_path(users(:admin))
    end

    assert_redirected_to admin_users_path
    assert_match(/last active admin/i, flash[:alert])
  end

  test "admin cannot hard-delete themselves" do
    sign_in_as users(:admin)
    User.create!(name: "Admin2", email_address: "a2@t.com", password: "secret", role: "admin")

    assert_no_difference -> { User.count } do
      delete admin_user_path(users(:admin))
    end

    assert_redirected_to admin_users_path
    assert_match(/deactivate yourself/i, flash[:alert])
  end

  test "admin index redirects to admin namespace" do
    sign_in_as users(:admin)

    get users_path
    assert_redirected_to admin_users_path
  end

  test "member index renders read-only roster" do
    sign_in_as users(:member)

    get users_path
    assert_response :success
    assert_select "h1", text: /Team/i
    assert_select "button", text: /^Deactivate/i, count: 1
  end

  test "admin users index lists active and deactivated sections" do
    sign_in_as users(:admin)

    get admin_users_path
    assert_response :success
    assert_select "h2", text: /Active/i
    assert_select "h2", text: /Deactivated/i
  end
end
