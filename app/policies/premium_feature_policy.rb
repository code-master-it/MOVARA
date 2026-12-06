# frozen_string_literal: true

class PremiumFeaturePolicy
  attr_reader :user

  def initialize(user)
    @user = user
  end

  def coach?
    user.present? && user.account_type_premium?
  end

  def strava?
    user.present? && user.strava_access?
  end
end
