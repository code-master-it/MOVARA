# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Notification do
  it 'belongs to a user and can be marked read' do
    user = create(:user)
    notification = user.notifications.create!(
      category: :streak,
      title: 'New streak',
      body: 'You started a new streak.',
      action_type: 'meal_streak_started',
      action_key: '2-current'
    )

    expect(notification).not_to be_read
    notification.mark_read!
    expect(notification).to be_read
  end
end
