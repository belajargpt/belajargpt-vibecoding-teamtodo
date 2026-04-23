class Invitation < ApplicationRecord
  DEFAULT_VALIDITY = 7.days

  belongs_to :invited_by,  class_name: "User", optional: true
  belongs_to :accepted_by, class_name: "User", optional: true

  normalizes :email, with: ->(e) { e.strip.downcase }

  validates :email, presence: true, format: URI::MailTo::EMAIL_REGEXP
  validates :token, presence: true, uniqueness: true

  before_validation :generate_token, on: :create
  before_validation :set_expiration, on: :create

  scope :pending, -> { where(accepted_at: nil).where("expires_at > ?", Time.current) }
  scope :expired, -> { where(accepted_at: nil).where(expires_at: ..Time.current) }
  scope :accepted, -> { where.not(accepted_at: nil) }

  def self.invite!(email:, invited_by:)
    normalized = email.to_s.strip.downcase
    pending.where(email: normalized).update_all(expires_at: Time.current)
    create!(email: normalized, invited_by: invited_by)
  end

  def pending?
    accepted_at.nil? && expires_at > Time.current
  end

  def expired?
    accepted_at.nil? && expires_at <= Time.current
  end

  def accept!(user_attributes)
    transaction do
      user = User.create!(user_attributes.merge(role: "member"))
      update!(accepted_at: Time.current, accepted_by: user)
      user
    end
  end

  private

  def generate_token
    self.token ||= SecureRandom.uuid
  end

  def set_expiration
    self.expires_at ||= DEFAULT_VALIDITY.from_now
  end
end
