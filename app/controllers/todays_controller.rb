class TodaysController < ApplicationController
  include FilterableByAssignee

  def show
    tasks = scope_by_assignee(Task.today)
    @overdue   = tasks.where("due_on < ?", Date.current).order(:due_on, :created_at)
    @due_today = tasks.where(due_on: Date.current).order(:created_at)
  end
end
