class Admin::DeletedTasksController < Admin::BaseController
  before_action :set_task, only: :restore

  def index
    @tasks = Task.deleted.includes(:assignee, :creator)
  end

  def restore
    @task.restore!
    redirect_to admin_deleted_tasks_path, notice: "Task restored."
  end

  private
    def set_task
      @task = Task.unscoped.find(params[:id])
    end
end
