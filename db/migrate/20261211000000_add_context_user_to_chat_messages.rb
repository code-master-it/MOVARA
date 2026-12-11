# frozen_string_literal: true

class AddContextUserToChatMessages < ActiveRecord::Migration[8.0]
  def up
    add_reference :chat_messages, :context_user, null: true, foreign_key: { to_table: :users }, index: false

    execute <<~SQL.squish
      UPDATE chat_messages
      SET context_user_id = user_id
      WHERE context_user_id IS NULL
    SQL

    change_column_null :chat_messages, :context_user_id, false
    add_index :chat_messages, %i[user_id context_user_id created_at], name: 'idx_chat_messages_on_owner_context_created'
  end

  def down
    remove_index :chat_messages, name: 'idx_chat_messages_on_owner_context_created'
    remove_reference :chat_messages, :context_user, foreign_key: { to_table: :users }
  end
end
