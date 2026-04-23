class InvitationsController < ApplicationController
  allow_unauthenticated_access only: %i[ show update ]

  before_action :set_invitation_by_token, only: %i[ show update ]

  def index
    @pending = Invitation.pending.order(created_at: :desc)
  end

  def new
    @invitation = Invitation.new
  end

  def create
    email = params.dig(:invitation, :email)

    if existing_user_for?(email)
      @invitation = Invitation.new(email: email)
      @invitation.errors.add(:email, "is already a team member")
      return render :new, status: :unprocessable_entity
    end

    @invitation = Invitation.invite!(email: email, invited_by: Current.user)
    render :create
  rescue ActiveRecord::RecordInvalid => e
    @invitation = e.record
    render :new, status: :unprocessable_entity
  end

  def show
    return render :invalid_link, status: :not_found unless @invitation&.pending?

    @user = User.new(email_address: @invitation.email)
  end

  def update
    return render :invalid_link, status: :not_found unless @invitation&.pending?

    @user = @invitation.accept!(
      name: params.dig(:user, :name),
      email_address: @invitation.email,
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

  def existing_user_for?(email)
    return false if email.blank?

    User.exists?(email_address: email.to_s.strip.downcase)
  end
end
