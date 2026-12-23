# frozen_string_literal: true

# Notifications stored their English text. They now keep only the number it mentions
# (days or weeks) and the text comes from the translations.
class ReplaceNotificationTextWithQuantity < ActiveRecord::Migration[8.0]
  def change
    add_column :notifications, :quantity, :integer

    up_only { execute "UPDATE notifications SET quantity = substring(body from '[0-9]+')::integer" }

    change_table :notifications, bulk: true do |t|
      t.remove :title, type: :string, null: false, default: ''
      t.remove :body, type: :text, null: false, default: ''
    end
  end
end
