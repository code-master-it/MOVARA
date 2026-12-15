# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/plans', type: :request do
  describe 'GET /plans as a visitor' do
    it 'renders the plan selection without authentication' do
      get plans_path

      expect(response).to be_successful
      expect(response.body).to include(I18n.t('plans.title'))
      expect(response.body).to include(*%i[free premium_monthly premium_semiannual premium_annual professional]
                                           .map { |key| I18n.t("plans.names.#{key}") })
      expect(response.body).to include(I18n.t('plans.features.strava_no'))
      expect(response.body).to include(I18n.t('plans.features.ai_no'))
      expect(response.body).to include(I18n.t('plans.payment_notice'))
      expect(response.body).to include(I18n.t('plans.cta.start_free'), I18n.t('plans.cta.choose'))
    end
  end

  describe 'GET /plans as an authenticated user' do
    it 'marks the current plan and keeps the others unavailable' do
      sign_in create(:user, account_type: :premium)

      get plans_path

      expect(response).to be_successful
      expect(response.body).to include(I18n.t('plans.cta.current'), I18n.t('plans.cta.soon'))
      expect(response.body).not_to include(I18n.t('plans.cta.choose'))
      expect(response.body).to include(I18n.t('user.plan', tier: I18n.t('plans.tiers.premium')))
    end
  end
end
