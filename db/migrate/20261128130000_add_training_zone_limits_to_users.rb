# frozen_string_literal: true

class AddTrainingZoneLimitsToUsers < ActiveRecord::Migration[8.0]
  def change
    change_table :users, bulk: true do |table|
      table.integer :zone_1_max, default: 119, null: false
      table.integer :zone_2_max, default: 139, null: false
      table.integer :zone_3_max, default: 159, null: false
      table.integer :zone_4_max, default: 179, null: false
    end
  end
end
