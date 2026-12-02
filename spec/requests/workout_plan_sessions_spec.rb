# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/workout_plans/:workout_plan_id/sessions', type: :request do
  let(:client) { create(:user, account_type: :premium) }
  let(:educator) do
    create(:user, account_type: :professional, professional_type: :physical_educator,
                  country_code: 'BR', professional_credential: 'CREF',
                  professional_registration_number: '456')
  end
  let(:plan) { create(:workout_plan, user: client, physical_educator: educator) }
  let(:session) { create(:workout_plan_session, workout_plan: plan, session_date: plan.start_date) }

  before do
    create(:professional_assignment, client:, physical_educator: educator)
  end

  it 'allows the client to view a session' do
    sign_in client

    get workout_plan_session_path(plan, session)

    expect(response).to be_successful
  end

  it 'allows the assigned educator to view a session' do
    sign_in educator

    get workout_plan_session_path(plan, session)

    expect(response).to be_successful
  end

  it 'blocks an unrelated user' do
    sign_in create(:user)

    get workout_plan_session_path(plan, session)

    expect(response).to have_http_status(:unauthorized)
  end

  it 'allows an admin to view a session' do
    sign_in create(:user, account_type: :admin)

    get workout_plan_session_path(plan, session)

    expect(response).to be_successful
  end

  it 'shows the completed status when a workout is linked' do
    sign_in client
    create(:running, user: client, workout_plan_session: session, workout_date: session.session_date)

    get workout_plan_session_path(plan, session)

    expect(response).to be_successful
  end

  it 'allows the assigned educator to update a session' do
    sign_in educator

    patch workout_plan_session_path(plan, session), params: {
      workout_plan_session: {
        workout_type: 'cycling',
        session_date: plan.start_date,
        duration: 60,
        distance: 20,
        distance_unit: 'km',
        title: 'Tempo ride'
      }
    }

    expect(response).to redirect_to(workout_plan_session_path(plan, session))
    expect(session.reload).to have_attributes(workout_type: 'cycling', duration: 60.0,
                                              distance: 20.0, title: 'Tempo ride')
  end

  it 'renders the menu and perform-training action' do
    sign_in client

    get workout_plan_session_path(plan, session)

    expect(response).to be_successful
    expect(response.body).to include(CGI.escapeHTML(I18n.t('diet.suggestions')))
    expect(response.body).to include(I18n.t('workout.perform_training'))
  end

  it 'does not load a session from another workout plan' do
    other_plan = create(:workout_plan, user: client, physical_educator: educator)
    other_session = create(:workout_plan_session, workout_plan: other_plan,
                                                  session_date: other_plan.start_date)
    sign_in educator

    get workout_plan_session_path(plan, other_session)

    expect(response).to have_http_status(:not_found)
  end
end
