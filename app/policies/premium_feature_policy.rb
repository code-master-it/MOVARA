# frozen_string_literal: true

class PremiumFeaturePolicy
  attr_reader :user

  def initialize(user)
    @user = user
  end

  def coach?
    user.present? && (user.account_type_premium? || user.account_type_professional?)
  end

  def strava?
    user.present? && user.strava_access?
  end
end
