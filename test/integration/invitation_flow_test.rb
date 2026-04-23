require "test_helper"

class InvitationFlowTest < ActionDispatch::IntegrationTest
  test "authenticated user can generate invite link with one click" do
    sign_in_as users(:admin)

    assert_difference -> { Invitation.count }, 1 do
      post invitations_path
    end

    assert_redirected_to invitations_path
    follow_redirect!
    assert_select "code", /\/invitations\//
    assert_select "button", text: "Copy link"
  end

  test "unauthenticated user cannot create invitation" do
    assert_no_difference -> { Invitation.count } do
      post invitations_path
    end
    assert_redirected_to new_session_path
  end

  test "invite acceptance creates member user and signs in" do
    invitation = invitations(:pending_one)

    get invitation_path(invitation.token)
    assert_response :success
    assert_select "h1", "Join the team"

    assert_difference -> { User.count }, 1 do
      patch invitation_path(invitation.token), params: {
        user: {
          name: "New Member",
          email_address: "new@teamtodo.test",
          password: "secret123",
          password_confirmation: "secret123"
        }
      }
    end

    new_user = User.find_by(email_address: "new@teamtodo.test")
    assert new_user
    assert_equal "member", new_user.role
    assert_equal "New Member", new_user.name
    assert_redirected_to root_path

    invitation.reload
    assert invitation.accepted_at.present?
    assert_equal new_user, invitation.accepted_by
  end

  test "invalid token returns friendly not-found" do
    get invitation_path("not-a-real-token")
    assert_response :not_found
    assert_select "h1", "Link no longer valid"
  end

  test "expired invitation returns friendly not-found" do
    get invitation_path(invitations(:expired).token)
    assert_response :not_found
  end

  test "already-accepted invitation returns friendly not-found" do
    get invitation_path(invitations(:accepted).token)
    assert_response :not_found
  end

  test "acceptance rejects an already-used email" do
    invitation = invitations(:pending_one)

    assert_no_difference -> { User.count } do
      patch invitation_path(invitation.token), params: {
        user: {
          name: "Dup",
          email_address: users(:member).email_address,
          password: "secret123",
          password_confirmation: "secret123"
        }
      }
    end
    assert_response :unprocessable_entity
  end

  test "authenticated user visiting an invite link redirects to root" do
    sign_in_as users(:admin)
    get invitation_path(invitations(:pending_one).token)
    assert_redirected_to root_path
    assert_match(/already signed in/i, flash[:alert])
  end

  test "pending invitations listed on index" do
    sign_in_as users(:admin)

    get invitations_path
    assert_response :success
    assert_select "li", minimum: 2
  end

  test "expired and accepted invitations not shown on index" do
    sign_in_as users(:admin)

    get invitations_path
    assert_response :success
    assert_no_match invitations(:expired).token, response.body
    assert_no_match invitations(:accepted).token, response.body
  end

  test "admin can revoke a pending invitation" do
    sign_in_as users(:admin)
    invite = invitations(:pending_one)

    delete invitation_path(invite.token)

    assert_redirected_to invitations_path
    invite.reload
    assert invite.expired?
  end
end
