# frozen_string_literal: true

class PlansController < ApplicationController
  PLANS_CATALOG = [
    { key: :free, tier: :free, price: '$0', period: nil, featured: false,
      features: %i[tracking strava_no ai_no].freeze }.freeze,
    { key: :premium_monthly, tier: :premium, price: '$4', period: :month, featured: false,
      features: %i[tracking strava ai].freeze }.freeze,
    { key: :premium_semiannual, tier: :premium, price: '$22', period: :six_months, featured: true,
      features: %i[tracking strava ai].freeze }.freeze,
    { key: :premium_annual, tier: :premium, price: '$44', period: :year, featured: false,
      features: %i[tracking strava ai].freeze }.freeze,
    { key: :professional, tier: :professional, price: '$5', period: :month, featured: false,
      features: %i[tracking strava ai professional_tools].freeze }.freeze
  ].freeze

  TIERS = %i[free premium professional].freeze

  def index
    @tiers = PLANS_CATALOG.group_by { |plan| plan[:tier] }
    @current_tier = current_user&.effective_account_type&.to_sym
  end
end
