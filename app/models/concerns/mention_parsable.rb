module MentionParsable
  extend ActiveSupport::Concern

  MENTION_PATTERN = /(?:^|\s)@([a-zA-Z][\w-]*)/

  included do
    before_validation :apply_mention_in_title
  end

  private

  def apply_mention_in_title
    return if title.blank?

    match = title.match(MENTION_PATTERN)
    return unless match

    mention = match[1]
    user    = User.active.find { |u| u.matches_mention?(mention) }
    return unless user

    self.assignee = user
    self.title    = title.sub(match[0], match[0].start_with?(" ") ? " " : "").strip.squeeze(" ")
  end
end
