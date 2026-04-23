class Task < ApplicationRecord
  include MentionParsable

  belongs_to :creator,      class_name: "User", optional: true
  belongs_to :assignee,     class_name: "User", optional: true
  belongs_to :completed_by, class_name: "User", optional: true

  validates :title, presence: true, length: { maximum: 255 }

  default_scope { where(deleted_at: nil) }

  scope :open,      -> { where(completed_at: nil) }
  scope :completed, -> { where.not(completed_at: nil) }
  scope :today,     -> { open.where(due_on: ..Date.current) }
  scope :upcoming,  -> { open.where(due_on: Date.current.tomorrow..) }
  scope :someday,   -> { open.where(due_on: nil) }

  def open?
    completed_at.nil?
  end

  def completed?
    completed_at.present?
  end

  def overdue?
    due_on.present? && due_on < Date.current && open?
  end

  def complete!(by:)
    update!(completed_at: Time.current, completed_by: by)
  end

  def reopen!
    update!(completed_at: nil, completed_by: nil)
  end

  def soft_delete!
    update!(deleted_at: Time.current)
  end

  def restore!
    update!(deleted_at: nil)
  end

  def deleted?
    deleted_at.present?
  end
end
