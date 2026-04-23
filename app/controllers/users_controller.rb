class UsersController < ApplicationController
  before_action :set_user, only: %i[ deactivate reactivate destroy ]
  before_action :require_admin, only: :destroy

  def index
    @active      = User.active.order(:name)
    @deactivated = User.deactivated.order(:name)
  end

  def deactivate
    if last_active_admin?(@user)
      redirect_to users_path, alert: "Can't deactivate the last active admin."
      return
    end

    @user.deactivate!

    if @user == Current.user
      terminate_session
      redirect_to new_session_path, notice: "You've been signed out."
    else
      redirect_to users_path, notice: "#{@user.name} deactivated."
    end
  end

  def reactivate
    @user.reactivate!
    redirect_to users_path, notice: "#{@user.name} reactivated."
  end

  def destroy
    if last_active_admin?(@user)
      redirect_to users_path, alert: "Can't remove the last active admin."
      return
    end

    if @user == Current.user
      redirect_to users_path, alert: "Deactivate yourself instead; an admin must remove you."
      return
    end

    name = @user.name
    @user.destroy
    redirect_to users_path, notice: "#{name} removed."
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def require_admin
    redirect_to users_path, alert: "Admin only." unless Current.user&.admin?
  end

  def last_active_admin?(user)
    user.admin? && user.deactivated_at.nil? && User.active.admins.count <= 1
  end
end
