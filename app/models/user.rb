class User < ApplicationRecord
  ROLES = %w[admin member].freeze

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :invitations_sent,     class_name: "Invitation", foreign_key: :invited_by_id,  dependent: :nullify
  has_many :accepted_invitations, class_name: "Invitation", foreign_key: :accepted_by_id, dependent: :nullify
  has_many :created_tasks,        class_name: "Task",       foreign_key: :creator_id,      dependent: :nullify
  has_many :assigned_tasks,       class_name: "Task",       foreign_key: :assignee_id,     dependent: :nullify
  has_many :completed_tasks,      class_name: "Task",       foreign_key: :completed_by_id, dependent: :nullify
  has_many :task_activities,      foreign_key: :actor_id,                                  dependent: :nullify

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address, presence: true, uniqueness: true, format: URI::MailTo::EMAIL_REGEXP
  validates :name, presence: true, length: { maximum: 100 }
  validates :role, inclusion: { in: ROLES }

  scope :active,      -> { where(deactivated_at: nil) }
  scope :deactivated, -> { where.not(deactivated_at: nil) }
  scope :admins,      -> { where(role: "admin") }

  def admin?
    role == "admin"
  end

  def first_name
    name.to_s.split.first.to_s
  end

  def matches_mention?(mention)
    mention_lower = mention.to_s.downcase
    name.to_s.downcase == mention_lower || first_name.downcase == mention_lower
  end

  def deactivated?
    deactivated_at.present?
  end

  def last_active_admin?
    admin? && deactivated_at.nil? && User.active.admins.count <= 1
  end

  def deactivate!
    update!(deactivated_at: Time.current)
  end

  def reactivate!
    update!(deactivated_at: nil)
  end
end
