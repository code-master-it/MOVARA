# frozen_string_literal: true

class PremiumTrialsController < ApplicationController
  before_action :authenticate_user!

  def create
    if current_user.activate_premium_trial
      redirect_to plans_path, notice: t('plans.trial.started')
    else
      redirect_to plans_path, alert: t('plans.trial.unavailable')
    end
  end
end
