class InvitationsController < ApplicationController
  allow_unauthenticated_access only: %i[ show update ]

  before_action :redirect_if_authenticated, only: %i[ show update ]
  before_action :set_invitation_by_token,   only: %i[ show update ]

  def index
    @pending    = Invitation.pending.order(created_at: :desc)
    @new_invite = flash[:invitation_token]&.then { |t| Invitation.find_by(token: t) }
  end

  def create
    invitation = Invitation.invite!(invited_by: Current.user)
    redirect_to invitations_path, flash: { invitation_token: invitation.token }
  end

  def show
    return render :invalid_link, status: :not_found unless @invitation&.pending?

    @user = User.new
  end

  def update
    return render :invalid_link, status: :not_found unless @invitation&.pending?

    @user = @invitation.accept!(
      name: params.dig(:user, :name),
      email_address: params.dig(:user, :email_address),
      password: params.dig(:user, :password),
      password_confirmation: params.dig(:user, :password_confirmation)
    )
    start_new_session_for @user
    redirect_to root_path, notice: "Welcome to TeamTodo, #{@user.name}."
  rescue ActiveRecord::RecordInvalid => e
    @user = e.record
    render :show, status: :unprocessable_entity
  end

  def destroy
    invitation = Invitation.find_by(token: params[:token])
    invitation&.update(expires_at: Time.current)
    redirect_to invitations_path, notice: "Invite link revoked."
  end

  private

  def set_invitation_by_token
    @invitation = Invitation.find_by(token: params[:token])
  end

  def redirect_if_authenticated
    redirect_to root_path, alert: "You're already signed in. Sign out first to accept an invite." if authenticated?
  end
end
