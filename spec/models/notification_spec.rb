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
  end

  it 'shows its text in the current language' do
    notification = described_class.new(action_type: 'weight_inactive', quantity: 8)

    expect(notification.body).to eq('Your weight has not been recorded for 8 days.')
    I18n.with_locale(:'pt-BR') do
      expect(notification.title).to eq('Registro de peso pausado')
      expect(notification.body).to eq('Seu peso não é registrado há 8 dias.')
    end
  end

  # Every type the service creates needs a text; an unknown one would show a raw key.
  it 'has a text in every language for each type' do
    types = Rails.root.join('app/services/streak_notification_service.rb').read.scan(/action_type: '(\w+)'/).flatten

    expect(types).not_to be_empty
    I18n.available_locales.product(types, %w[title body]).each do |locale, type, part|
      expect(I18n.exists?("notifications.#{type}.#{part}", locale)).to be(true), "#{locale} #{type} #{part}"
    end
  end
end
