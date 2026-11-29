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
