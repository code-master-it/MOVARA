# frozen_string_literal: true

module PremiumTrial
  extend ActiveSupport::Concern

  def premium_trial_active?
    account_type_free? && premium_trial_started_at.present? && premium_trial_ends_at.present? &&
      premium_trial_started_at <= Time.current && Time.current < premium_trial_ends_at
  end

  def activate_premium_trial
    with_lock do
      if account_type_free? && premium_trial_started_at.nil?
        now = Time.current
        update!(premium_trial_started_at: now, premium_trial_ends_at: now + 1.month)
        true
      else
        false
      end
    end
  end

  def effective_account_type
    premium_trial_active? ? 'premium' : account_type
  end
end
