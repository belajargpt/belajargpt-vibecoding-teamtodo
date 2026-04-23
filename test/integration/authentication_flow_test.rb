require "test_helper"

class AuthenticationFlowTest < ActionDispatch::IntegrationTest
  test "admin bootstrap: first visit allows signup" do
    TaskActivity.delete_all
    Task.unscoped.delete_all
    Invitation.delete_all
    Session.delete_all
    User.delete_all

    get new_registration_path
    assert_response :success
    assert_select "h1", "Create your admin account"
  end

  test "admin bootstrap: creating first user auto-assigns admin role and signs in" do
    TaskActivity.delete_all
    Task.unscoped.delete_all
    Invitation.delete_all
    Session.delete_all
    User.delete_all

    assert_difference -> { User.count }, 1 do
      post registrations_path, params: {
        user: {
          name: "William",
          email_address: "will@teamtodo.test",
          password: "secret123",
          password_confirmation: "secret123"
        }
      }
    end

    user = User.last
    assert user.admin?, "first user must be admin"
    assert_equal "will@teamtodo.test", user.email_address
    assert_redirected_to root_path
    assert_match(/admin/i, flash[:notice])
    follow_redirect!
    assert_response :success
  end

  test "signup closed once a user exists" do
    # fixtures loaded, so users already exist
    get new_registration_path
    assert_redirected_to new_session_path
    assert_equal "Signup is closed. Ask an admin to invite you.", flash[:alert]
  end

  test "post to registrations rejected when users exist" do
    assert_no_difference -> { User.count } do
      post registrations_path, params: {
        user: {
          name: "Hacker",
          email_address: "hacker@x.com",
          password: "secret123",
          password_confirmation: "secret123"
        }
      }
    end
    assert_redirected_to new_session_path
  end

  test "authenticated user visiting /session/new redirects to root" do
    sign_in_as users(:admin)
    get new_session_path
    assert_redirected_to root_path
  end

  test "authenticated user visiting /registrations/new redirects to root" do
    sign_in_as users(:admin)
    get new_registration_path
    assert_redirected_to root_path
  end

  test "authenticated user visiting an invite link redirects to root with alert" do
    sign_in_as users(:admin)
    get invitation_path(invitations(:pending_one).token)
    assert_redirected_to root_path
    assert_match(/already signed in/i, flash[:alert])
  end

  test "invalid signup re-renders form" do
    TaskActivity.delete_all
    Task.unscoped.delete_all
    Invitation.delete_all
    Session.delete_all
    User.delete_all

    post registrations_path, params: {
      user: {
        name: "",
        email_address: "invalid",
        password: "x",
        password_confirmation: "y"
      }
    }
    assert_response :unprocessable_entity
  end
end
