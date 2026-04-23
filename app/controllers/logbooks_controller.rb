class LogbooksController < ApplicationController
  include FilterableByAssignee

  def show
    tasks   = scope_by_assignee(Task.completed).order(completed_at: :desc).limit(200)
    @groups = tasks.group_by { |t| t.completed_at.to_date }
  end
end
