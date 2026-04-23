require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  test "auto-generates token and expires_at on create" do
    invitation = Invitation.create!(invited_by: users(:admin))
    assert_match(/\A[0-9a-f-]{36}\z/, invitation.token)
    assert invitation.expires_at > Time.current
    assert invitation.expires_at <= 7.days.from_now + 1.second
  end

  test "pending scope returns only non-accepted, non-expired" do
    pending = Invitation.pending
    assert_includes pending, invitations(:pending_one)
    assert_includes pending, invitations(:pending_two)
    assert_not_includes pending, invitations(:expired)
    assert_not_includes pending, invitations(:accepted)
  end

  test "expired scope returns only expired, non-accepted" do
    expired = Invitation.expired
    assert_includes expired, invitations(:expired)
    assert_not_includes expired, invitations(:pending_one)
    assert_not_includes expired, invitations(:accepted)
  end

  test "invite! creates a pending invitation" do
    invitation = Invitation.invite!(invited_by: users(:admin))
    assert invitation.pending?
    assert_equal users(:admin), invitation.invited_by
  end

  test "accept! creates member user and marks invitation accepted" do
    invitation = invitations(:pending_one)
    assert invitation.pending?

    user = invitation.accept!(
      name: "Budi",
      email_address: "budi@teamtodo.test",
      password: "secret123",
      password_confirmation: "secret123"
    )

    assert user.persisted?
    assert_equal "member", user.role
    assert_equal "budi@teamtodo.test", user.email_address
    invitation.reload
    assert invitation.accepted_at.present?
    assert_equal user, invitation.accepted_by
  end

  test "accept! rolls back on invalid user" do
    invitation = invitations(:pending_one)

    assert_raises(ActiveRecord::RecordInvalid) do
      invitation.accept!(
        name: "",
        email_address: "badformat",
        password: "x",
        password_confirmation: "y"
      )
    end

    invitation.reload
    assert_nil invitation.accepted_at
    assert_nil invitation.accepted_by
  end

  test "pending? returns true for non-accepted non-expired" do
    assert invitations(:pending_one).pending?
    assert_not invitations(:expired).pending?
    assert_not invitations(:accepted).pending?
  end

  test "expired? returns true for past expires_at and not accepted" do
    assert invitations(:expired).expired?
    assert_not invitations(:pending_one).expired?
    assert_not invitations(:accepted).expired?
  end
end
