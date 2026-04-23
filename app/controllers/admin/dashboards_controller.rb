class Admin::DashboardsController < Admin::BaseController
  def show
    @active_members      = User.active.count
    @deactivated_members = User.deactivated.count
    @pending_invites     = Invitation.pending.count
    @open_tasks          = Task.open.count
    @completed_today     = Task.completed.where(completed_at: Date.current.all_day).count
    @overdue_tasks       = Task.open.where(due_on: ..Date.current.yesterday).count
    @recent_activity     = TaskActivity.where(created_at: 7.days.ago..).count
  end
end
