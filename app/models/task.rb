class Task < ApplicationRecord
  include MentionParsable
  include ActivityRecorder

  belongs_to :creator,      class_name: "User", optional: true
  belongs_to :assignee,     class_name: "User", optional: true
  belongs_to :completed_by, class_name: "User", optional: true

  has_many :activities, class_name: "TaskActivity", dependent: :destroy

  validates :title, presence: true, length: { maximum: 255 }

  before_save :nullify_blank_notes

  default_scope { where(deleted_at: nil) }

  scope :open,      -> { where(completed_at: nil) }
  scope :completed, -> { where.not(completed_at: nil) }
  scope :today,     -> { open.where(due_on: ..Date.current) }
  scope :upcoming,  -> { open.where(due_on: Date.current.tomorrow..) }
  scope :someday,   -> { open.where(due_on: nil) }

  def self.deleted
    unscope(where: :deleted_at).where.not(deleted_at: nil).order(deleted_at: :desc)
  end

  def open?
    completed_at.nil?
  end

  def completed?
    completed_at.present?
  end

  def overdue?
    due_on.present? && due_on < Date.current && open?
  end

  def deleted?
    deleted_at.present?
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

  private

  def nullify_blank_notes
    self.notes = nil if notes.blank?
  end
end
