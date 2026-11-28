# frozen_string_literal: true

class AddTrainingZoneLimitsToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :zone_1_max, :integer, default: 119, null: false
    add_column :users, :zone_2_max, :integer, default: 139, null: false
    add_column :users, :zone_3_max, :integer, default: 159, null: false
    add_column :users, :zone_4_max, :integer, default: 179, null: false
  end
end
