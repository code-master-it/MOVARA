# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/notifications', type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  it 'lists notifications' do
    user.notifications.create!(
      category: :weight,
      title: 'Weight tracking paused',
      body: 'Record your weight.',
      action_type: 'weight_inactive',
      action_key: 'test-weight'
    )

    get notifications_path

    expect(response).to be_successful
    expect(response.body).to include('Weight tracking paused')
  end

  it 'shows no common-user notifications for a professional' do
    professional = create(
      :user,
      account_type: :professional,
      professional_type: :nutritionist,
      country_code: 'BR',
      professional_credential: 'CRN',
      professional_registration_number: '123'
    )
    professional.notifications.create!(
      category: :weight,
      title: 'Old user notification',
      body: 'This should not appear.',
      action_type: 'weight_inactive',
      action_key: 'professional-test'
    )
    sign_out user
    sign_in professional

    get notifications_path

    expect(response).to be_successful
    expect(response.body).not_to include('Old user notification')
  end

  it 'marks a notification as read' do
    notification = user.notifications.create!(
      category: :workout,
      title: 'Workout streak',
      body: 'Train again.',
      action_type: 'workout_inactive',
      action_key: 'test-workout'
    )

    patch mark_read_notification_path(notification)

    expect(notification.reload).to be_read
  end
end
