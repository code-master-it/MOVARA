# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/plans', type: :request do
  include ActiveSupport::Testing::TimeHelpers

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

  describe 'premium trial' do
    let(:user) { create(:user, account_type: :free) }

    it 'requires authentication' do
      post premium_trial_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it 'offers activation, grants access and expires without allowing another trial' do
      sign_in user
      get plans_path
      expect(response.body).to include(I18n.t('plans.trial.start'))

      post premium_trial_path
      expect(response).to redirect_to(plans_path)
      expect(user.reload.premium_trial_started_at).to be_present
      get plans_path
      expect(response.body).to include(I18n.t('plans.trial.active_until',
                                              date: I18n.l(user.premium_trial_ends_at, format: :short)))
      expect(response.body).to include(I18n.t('user.plan', tier: I18n.t('plans.tiers.premium')))
      get chats_path
      expect(response).to have_http_status(:ok)

      travel_to user.premium_trial_ends_at, with_usec: true do
        get chats_path
        expect(response).to redirect_to(plans_path)
        get plans_path
        expect(response.body).to include(I18n.t('plans.trial.expired'))
        expect(response.body).not_to include(I18n.t('plans.trial.start'))
        post premium_trial_path
        expect(flash[:alert]).to eq(I18n.t('plans.trial.unavailable'))
      end
    end

    it 'returns new visitors to plans to explicitly start their trial' do
      get new_user_registration_path(trial: '1')
      expect(response.body).to include('name="trial"')

      post user_registration_path, params: { trial: '1', user: {
        name: 'Ana', email: 'trial@example.com', password: 'password123', password_confirmation: 'password123'
      } }
      expect(response).to redirect_to(plans_path)
      expect(User.find_by!(email: 'trial@example.com').premium_trial_started_at).to be_nil
    end

    it 'does not accept account type or trial fields on registration or account update' do
      post user_registration_path, params: { user: {
        name: 'Ana', email: 'protected@example.com', password: 'password123', password_confirmation: 'password123',
        account_type: 'admin', premium_trial_ends_at: 1.year.from_now
      } }
      registered = User.find_by!(email: 'protected@example.com')
      expect(registered.account_type).to eq('free')
      expect(registered.premium_trial_ends_at).to be_nil

      patch user_registration_path, params: { user: {
        current_password: 'password123', account_type: 'premium', premium_trial_started_at: Time.current,
        premium_trial_ends_at: 1.year.from_now
      } }
      expect(registered.reload.account_type).to eq('free')
      expect(registered.premium_trial_started_at).to be_nil
      expect(registered.premium_trial_ends_at).to be_nil
    end
  end
end
