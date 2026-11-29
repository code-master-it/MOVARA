# frozen_string_literal: true

class CreateNotifications < ActiveRecord::Migration[8.0]
  def change # rubocop:disable Metrics/MethodLength
    create_table :notifications do |t|
      t.references :user, null: false, foreign_key: true
      t.string :category, null: false
      t.string :title, null: false
      t.text :body, null: false
      t.string :action_type
      t.string :action_key
      t.datetime :read_at

      t.timestamps
      t.index %i[user_id action_type action_key], unique: true,
                                                  name: 'index_notifications_on_user_action'
    end
  end # rubocop:enable Metrics/MethodLength
end
