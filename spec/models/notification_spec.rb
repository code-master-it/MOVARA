# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Notification do
  it 'belongs to a user and can be marked read' do
    user = create(:user)
    notification = user.notifications.create!(
      category: :streak,
      quantity: 2,
      action_type: 'meal_streak_started',
      action_key: '2-current'
    )

    expect(notification).not_to be_read
    notification.mark_read!
    expect(notification).to be_read
    expect(notification.title).to eq('New streak started')
    expect(notification.body).to include('2 weeks')
  end
end
