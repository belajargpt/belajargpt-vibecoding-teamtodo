class UsersController < ApplicationController
  before_action :set_user, only: :deactivate

  def index
    if Current.user.admin?
      redirect_to admin_users_path
      return
    end

    @active = User.active.order(:name)
  end

  def deactivate
    unless @user == Current.user
      redirect_to root_path, alert: "Admin only."
      return
    end

    if @user.last_active_admin?
      redirect_to users_path, alert: "Can't deactivate the last active admin."
      return
    end

    @user.deactivate!
    terminate_session
    redirect_to new_session_path, notice: "You've been signed out."
  end

  private
    def set_user
      @user = User.find(params[:id])
    end
end
