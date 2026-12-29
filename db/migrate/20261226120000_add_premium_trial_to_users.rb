# frozen_string_literal: true

class AddPremiumTrialToUsers < ActiveRecord::Migration[8.0]
  def change
    change_table :users, bulk: true do |t|
      t.datetime :premium_trial_started_at
      t.datetime :premium_trial_ends_at
    end
  end
end
