class SomedaysController < ApplicationController
  include FilterableByAssignee

  def show
    @tasks = scope_by_assignee(Task.someday).order(:created_at)
  end
end
