class UpcomingsController < ApplicationController
  include FilterableByAssignee

  def show
    @groups = scope_by_assignee(Task.upcoming).order(:due_on, :created_at).group_by(&:due_on)
  end
end
