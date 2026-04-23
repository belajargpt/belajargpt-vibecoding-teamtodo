class TasksController < ApplicationController
  before_action :set_task,      only: %i[ show edit update destroy complete reopen ]
  before_action :require_admin, only: :destroy

  def show
  end

  def new
    @task = Task.new
  end

  def create
    @task = Task.new(task_params)
    @task.creator  = Current.user
    @task.assignee ||= Current.user

    if @task.save
      respond_to do |format|
        format.html         { redirect_back_or_to root_path, notice: "Task added." }
        format.turbo_stream
      end
    else
      respond_to do |format|
        format.html         { render :new, status: :unprocessable_entity }
        format.turbo_stream { render turbo_stream: turbo_stream.replace("new_task_form", partial: "tasks/form", locals: { task: @task }), status: :unprocessable_entity }
      end
    end
  end

  def edit
  end

  def update
    if @task.update(task_params)
      respond_to do |format|
        format.html         { redirect_back_or_to root_path, notice: "Task updated." }
        format.turbo_stream { render turbo_stream: turbo_stream.replace(@task, partial: "tasks/task", locals: { task: @task }) }
      end
    else
      respond_to do |format|
        format.html         { render :edit, status: :unprocessable_entity }
        format.turbo_stream { render turbo_stream: turbo_stream.replace(@task, partial: "tasks/form", locals: { task: @task }), status: :unprocessable_entity }
      end
    end
  end

  def destroy
    @task.soft_delete!
    respond_to do |format|
      format.html         { redirect_back_or_to root_path, notice: "Task deleted." }
      format.turbo_stream { render turbo_stream: turbo_stream.remove(@task) }
    end
  end

  def complete
    @task.complete!(by: Current.user)
    respond_to do |format|
      format.html         { redirect_back_or_to root_path }
      format.turbo_stream { render turbo_stream: turbo_stream.remove(@task) }
    end
  end

  def reopen
    @task.reopen!
    respond_to do |format|
      format.html         { redirect_back_or_to root_path }
      format.turbo_stream { render turbo_stream: turbo_stream.remove(@task) }
    end
  end

  private

  def set_task
    @task = Task.find(params[:id])
  end

  def task_params
    params.expect(task: [ :title, :notes, :due_on, :assignee_id ])
  end

  def require_admin
    redirect_to root_path, alert: "Admin only." unless Current.user&.admin?
  end
end
