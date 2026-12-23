# frozen_string_literal: true

class ChatMessage < ApplicationRecord
  belongs_to :user
  belongs_to :context_user, class_name: 'User', inverse_of: :context_chat_messages

  validates :role, presence: true, inclusion: { in: %w[user assistant system] }
  validates :content, presence: true

  scope :ordered, -> { order(:created_at, :id) }
  scope :for_context, ->(context_user) { where(context_user_id: context_user.id) }
end
