class InvitationsController < ApplicationController
  allow_unauthenticated_access only: %i[ show update ]

  before_action :redirect_if_authenticated, only: %i[ show update ]
  before_action :set_invitation_by_token,   only: %i[ show update ]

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

  private

  def set_invitation_by_token
    @invitation = Invitation.find_by(token: params[:token])
  end

  def redirect_if_authenticated
    redirect_to root_path, alert: "You're already signed in. Sign out first to accept an invite." if authenticated?
  end
end
