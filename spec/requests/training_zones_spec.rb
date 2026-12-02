# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/training_zones', type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  it 'renders zones and the predominant zone for the last week' do
    create(:running, user: user, workout_date: Date.current, average_heart_rate: 145)
    create(:running, user: user, workout_date: 2.days.ago, average_heart_rate: 150)
    create(:cycling, user: user, workout_date: 3.days.ago, average_heart_rate: 125)

    get training_zones_path

    expect(response).to be_successful
    expect(response.body).to include(I18n.t('training_zones.predominant_period', count: 7))
  end

  it 'filters the predominant zone by workout type' do
    create(:running, user: user, workout_date: Date.current, average_heart_rate: 145)
    create(:cycling, user: user, workout_date: Date.current, average_heart_rate: 125)

    get training_zones_path, params: { type: :running }

    expect(response).to be_successful
    expect(response.body).to include(I18n.t('training_zones.names.zone_3'))
    expect(response.body).to include(I18n.t('training_zones.heart_rate_chart'))
  end

  it 'updates personal zone limits' do
    patch update_training_zones_path,
          params: { user: { zone_1_max: 130, zone_2_max: 150, zone_3_max: 170, zone_4_max: 190 } }

    expect(response).to redirect_to(training_zones_path)
    user.reload
    expect([user.zone_1_max, user.zone_2_max, user.zone_3_max, user.zone_4_max]).to eq([130, 150, 170, 190])
  end

  it 'rejects zone limits that do not increase' do
    patch update_training_zones_path,
          params: { user: { zone_1_max: 150, zone_2_max: 140, zone_3_max: 170, zone_4_max: 190 } }

    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'returns 422 when a zone limit is empty' do
    original_limits = [user.zone_1_max, user.zone_2_max, user.zone_3_max, user.zone_4_max]

    patch update_training_zones_path,
          params: { user: { zone_1_max: '', zone_2_max: 150, zone_3_max: 170, zone_4_max: 190 } }

    expect(response).to have_http_status(:unprocessable_content)
    user.reload
    expect([user.zone_1_max, user.zone_2_max, user.zone_3_max, user.zone_4_max]).to eq(original_limits)
  end

  it 'redirects an unauthenticated visitor to sign in' do
    sign_out user

    get training_zones_path

    expect(response).to have_http_status(:found)
  end

  it 'filters by an explicit date range' do
    create(:running, user: user, workout_date: 10.days.ago, average_heart_rate: 170)
    create(:running, user: user, workout_date: 5.days.ago, average_heart_rate: 150)

    get training_zones_path, params: { start_date: 6.days.ago.to_s, end_date: Date.current.to_s }

    expect(response).to be_successful
    expect(response.body).to include(I18n.t('training_zones.predominant_period', count: 7))
  end

  it 'supports quick period filters with 30 days' do
    get training_zones_path, params: { period_in_days: 30 }

    expect(response).to be_successful
    expect(response.body).to include(I18n.t('training_zones.predominant_period', count: 30))
  end
end
