class RegistrationsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  before_action :redirect_if_authenticated
  before_action :ensure_bootstrap_open

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params.merge(role: "admin"))
    if @user.save
      start_new_session_for @user
      redirect_to root_path, notice: "Welcome to TeamTodo. You're the admin."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.expect(user: [ :name, :email_address, :password, :password_confirmation ])
  end

  def ensure_bootstrap_open
    return if User.none?

    redirect_to new_session_path, alert: "Signup is closed. Ask an admin to invite you."
  end

  def redirect_if_authenticated
    redirect_to root_path if authenticated?
  end
end
