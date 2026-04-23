require "test_helper"

class UserRemovalTest < ActionDispatch::IntegrationTest
  test "any member can deactivate another member" do
    sign_in_as users(:member)
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "secret", role: "member")

    patch deactivate_user_path(target)

    assert_redirected_to users_path
    target.reload
    assert target.deactivated?
  end

  test "any member can reactivate a deactivated user" do
    sign_in_as users(:admin)
    target = users(:deactivated)

    patch reactivate_user_path(target)

    assert_redirected_to users_path
    target.reload
    assert_not target.deactivated?
  end

  test "deactivating yourself signs you out" do
    sign_in_as users(:member)

    patch deactivate_user_path(users(:member))

    assert_redirected_to new_session_path
    follow_redirect!
    assert_response :success
    users(:member).reload
    assert users(:member).deactivated?
  end

  test "admin can hard-delete a member; tasks/invitations nullify" do
    sign_in_as users(:admin)
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "secret", role: "member")
    invite = Invitation.create!(email: "sent-by-temp@t.com", invited_by: target)

    assert_difference -> { User.count }, -1 do
      delete user_path(target)
    end

    assert_redirected_to users_path
    invite.reload
    assert_nil invite.invited_by_id
  end

  test "non-admin cannot hard-delete" do
    sign_in_as users(:member)
    target = User.create!(name: "Temp", email_address: "temp@t.com", password: "secret", role: "member")

    assert_no_difference -> { User.count } do
      delete user_path(target)
    end

    assert_redirected_to users_path
    assert_equal "Admin only.", flash[:alert]
  end

  test "cannot deactivate the last active admin" do
    sign_in_as users(:admin)
    # ensure only one active admin (fixture has 1 admin)
    assert_equal 1, User.active.admins.count

    patch deactivate_user_path(users(:admin))

    assert_redirected_to users_path
    assert_match(/last active admin/i, flash[:alert])
    users(:admin).reload
    assert_not users(:admin).deactivated?
  end

  test "cannot hard-delete the last active admin" do
    sign_in_as users(:admin)

    assert_no_difference -> { User.count } do
      delete user_path(users(:admin))
    end

    assert_redirected_to users_path
    assert_match(/last active admin/i, flash[:alert])
  end

  test "admin cannot hard-delete themselves" do
    sign_in_as users(:admin)
    second_admin = User.create!(name: "Admin2", email_address: "a2@t.com", password: "secret", role: "admin")
    # now 2 active admins, so last-admin guard won't trigger

    assert_no_difference -> { User.count } do
      delete user_path(users(:admin))
    end

    assert_redirected_to users_path
    assert_match(/deactivate yourself/i, flash[:alert])
  end

  test "index lists active and deactivated sections" do
    sign_in_as users(:admin)

    get users_path
    assert_response :success
    assert_select "h2", text: /Active/i
    assert_select "h2", text: /Deactivated/i
  end
end
