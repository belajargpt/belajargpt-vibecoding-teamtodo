require "test_helper"

class InvitationFlowTest < ActionDispatch::IntegrationTest
  test "admin creates invitation and sees copy link" do
    sign_in_as users(:admin)

    assert_difference -> { Invitation.count }, 1 do
      post invitations_path, params: { invitation: { email: "newbie@teamtodo.test" } }
    end

    assert_response :success
    assert_select "code", /\/invitations\//
    assert_select "button", "Copy link"
  end

  test "unauthenticated user cannot create invitation" do
    assert_no_difference -> { Invitation.count } do
      post invitations_path, params: { invitation: { email: "x@y.com" } }
    end
    assert_redirected_to new_session_path
  end

  test "invitation acceptance creates member user and signs in" do
    invitation = invitations(:pending_one)

    get invitation_path(invitation.token)
    assert_response :success
    assert_select "h1", "Join the team"

    assert_difference -> { User.count }, 1 do
      patch invitation_path(invitation.token), params: {
        user: {
          name: "New Member",
          password: "secret123",
          password_confirmation: "secret123"
        }
      }
    end

    new_user = User.find_by(email_address: invitation.email)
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

  test "re-invite same email expires the old invitation and creates new" do
    sign_in_as users(:admin)

    original = invitations(:pending_one)
    assert original.pending?

    assert_difference -> { Invitation.count }, 1 do
      post invitations_path, params: { invitation: { email: original.email } }
    end

    original.reload
    assert original.expired?
  end

  test "cannot invite existing team member" do
    sign_in_as users(:admin)

    assert_no_difference -> { Invitation.count } do
      post invitations_path, params: { invitation: { email: users(:member).email_address } }
    end
    assert_response :unprocessable_entity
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
end
