# frozen_string_literal: true

class LandingController < ApplicationController
  layout 'marketing'

  def index
    @tiers = PlansController::PLANS_CATALOG.group_by { |plan| plan[:tier] }
    @current_tier = current_user&.account_type&.to_sym
  end
end
