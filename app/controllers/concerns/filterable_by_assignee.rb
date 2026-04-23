module FilterableByAssignee
  extend ActiveSupport::Concern

  included do
    helper_method :assignee_filter, :assigned_to_me?
  end

  private

  def assignee_filter
    params[:filter].in?(%w[ me everyone ]) ? params[:filter] : "me"
  end

  def assigned_to_me?
    assignee_filter == "me"
  end

  def scope_by_assignee(relation)
    assigned_to_me? ? relation.where(assignee: Current.user) : relation
  end
end
