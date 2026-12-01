# frozen_string_literal: true

class AddAverageHeartRateToWorkouts < ActiveRecord::Migration[8.0]
  def change
    return if column_exists?(:workouts, :average_heart_rate)

    add_column :workouts, :average_heart_rate, :integer
  end
end
