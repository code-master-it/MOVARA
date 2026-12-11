# frozen_string_literal: true

require 'rails_helper'

RSpec.describe StreakNotificationService do
  let(:user) { create(:user) }

  it 'creates an inactivity notification after 7 days without weighing' do
    create(:weight, user: user, weight_date: 8.days.ago.to_date)

    notifications = described_class.new(user, now: Time.current).call

    expect(notifications).to include(
      have_attributes(action_type: 'weight_inactive', category: 'weight')
    )
  end

  it 'creates an inactivity notification after 7 days without workouts' do
    create(:running, user: user, workout_date: 9.days.ago.to_date)

    notifications = described_class.new(user, now: Time.current).call

    expect(notifications).to include(
      have_attributes(action_type: 'workout_inactive', category: 'workout')
    )
  end

  it 'creates a notification when a meal diary streak reaches 2 weeks' do
    create(:meal_diary, user: user, diary_date: Date.current)
    create(:meal_diary, user: user, diary_date: 1.week.ago.to_date)

    notifications = described_class.new(user, now: Time.current).call

    expect(notifications).to include(
      have_attributes(action_type: 'meal_streak_started', category: 'streak')
    )
  end

  it 'does not create notifications for professional accounts' do
    professional = create(
      :user,
      account_type: :professional,
      professional_type: :nutritionist,
      country_code: 'BR',
      professional_credential: 'CRN',
      professional_registration_number: '123'
    )
    create(:weight, user: professional, weight_date: 8.days.ago.to_date)

    notifications = described_class.new(professional, now: Time.current).call

    expect(notifications).to be_empty
    expect(professional.notifications).to be_empty
  end

  it 'does not duplicate an already generated notification' do
    create(:weight, user: user, weight_date: 8.days.ago.to_date)

    described_class.new(user, now: Time.current).call
    expect { described_class.new(user, now: Time.current).call }.not_to change(Notification, :count)
  end
end
