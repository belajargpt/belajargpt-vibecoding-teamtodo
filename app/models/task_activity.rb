class TaskActivity < ApplicationRecord
  ACTIONS = %w[ created edited completed reopened reassigned deleted restored ].freeze

  belongs_to :task, -> { unscope(where: :deleted_at) }
  belongs_to :actor, class_name: "User", optional: true

  validates :action, presence: true, inclusion: { in: ACTIONS }

  before_update :raise_readonly

  scope :chronological, -> { order(created_at: :asc) }
  scope :newest_first,  -> { order(created_at: :desc) }

  private

  # Activities are append-only. Destroys still work (cascade on task delete),
  # but updates are blocked at the model layer — no controller exposes #update
  # either.
  def raise_readonly
    raise ActiveRecord::ReadOnlyRecord, "TaskActivity is append-only"
  end
end
