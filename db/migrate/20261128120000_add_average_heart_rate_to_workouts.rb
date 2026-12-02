# frozen_string_literal: true

class AddAverageHeartRateToWorkouts < ActiveRecord::Migration[8.0]
  def up
    add_column :workouts, :average_heart_rate, :integer unless column_exists?(:workouts, :average_heart_rate)
  end

  def down
    remove_column :workouts, :average_heart_rate if column_exists?(:workouts, :average_heart_rate)
  end
end
