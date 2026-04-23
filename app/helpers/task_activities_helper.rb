module TaskActivitiesHelper
  def describe_activity(activity)
    actor = activity.actor&.name || "A removed user"

    case activity.action
    when "created"    then "#{actor} created this task"
    when "edited"     then "#{actor} edited the task#{edit_detail(activity)}"
    when "completed"  then "#{actor} completed it"
    when "reopened"   then "#{actor} reopened it"
    when "reassigned" then "#{actor} reassigned#{reassignment_detail(activity)}"
    when "deleted"    then "#{actor} deleted it"
    when "restored"   then "#{actor} restored it"
    else                   "#{actor} #{activity.action}"
    end
  end

  private

  def edit_detail(activity)
    return "" unless activity.changeset.is_a?(Hash)

    fields = activity.changeset.keys.reject { |k| k == "assignee_id" }
    if fields.empty? && activity.changeset["assignee_id"]
      reassignment_detail(activity)
    elsif fields.any?
      " (#{fields.join(', ')})"
    else
      ""
    end
  end

  def reassignment_detail(activity)
    return "" unless activity.changeset.is_a?(Hash)

    old_id, new_id = activity.changeset["assignee_id"]
    new_user = User.find_by(id: new_id)
    return "" unless new_user

    " to #{new_user.name}"
  end
end
