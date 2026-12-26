# frozen_string_literal: true

class Notification < ApplicationRecord
  belongs_to :user

  enum :category, { weight: 'weight', workout: 'workout', streak: 'streak', invitation: 'invitation' },
       prefix: true, validate: true

  validates :action_type, :action_key, presence: true
  validates :action_key, uniqueness: { scope: %i[user_id action_type] }

  scope :unread, -> { where(read_at: nil) }
  scope :recent, -> { order(created_at: :desc) }

  # The text is built when shown, so it follows the reader's current language.
  def title
    I18n.t("notifications.#{action_type}.title")
  end

  def body
    I18n.t("notifications.#{action_type}.body", count: quantity)
  end

  def read?
    read_at.present?
  end

  def mark_read!
    update!(read_at: Time.current) unless read?
  end
end
