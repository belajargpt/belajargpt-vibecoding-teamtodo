module ActivityRecorder
  extend ActiveSupport::Concern

  TRACKED_ATTRIBUTES = %w[ title notes due_on ].freeze

  included do
    after_create_commit  :record_created
    after_update_commit  :record_lifecycle_change
  end

  private

  def record_created
    activities.create!(action: "created", actor: Current.user)
  end

  def record_lifecycle_change
    case
    when saved_change_to_deleted_at?
      action = deleted_at.present? ? "deleted" : "restored"
      activities.create!(action: action, actor: Current.user)
    when saved_change_to_completed_at?
      action = completed_at.present? ? "completed" : "reopened"
      activities.create!(action: action, actor: Current.user)
    when saved_change_to_assignee_id? && tracked_attribute_changes.empty?
      activities.create!(
        action: "reassigned",
        actor: Current.user,
        changeset: { "assignee_id" => saved_change_to_assignee_id }
      )
    when tracked_attribute_changes.any? || saved_change_to_assignee_id?
      changeset = tracked_attribute_changes
      changeset["assignee_id"] = saved_change_to_assignee_id if saved_change_to_assignee_id?
      activities.create!(action: "edited", actor: Current.user, changeset: changeset)
    end
  end

  def tracked_attribute_changes
    saved_changes.slice(*TRACKED_ATTRIBUTES).transform_values { |(old, new)| [ old, new ] }
  end
end
