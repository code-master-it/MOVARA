# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PremiumFeaturePolicy do
  it 'allows premium users to access coach and premium users plus elevated accounts to access Strava' do
    premium = create(:user, account_type: :premium)
    professional = create(:user, account_type: :professional, professional_type: :nutritionist,
                                 country_code: 'BR', professional_credential: 'CRN',
                                 professional_registration_number: '123')
    admin = create(:user, account_type: :admin)

    expect(described_class.new(premium).coach?).to be(true)
    expect(described_class.new(professional).coach?).to be(true)

    [premium, professional, admin].each do |user|
      expect(described_class.new(user).strava?).to be(true)
    end

    expect(described_class.new(admin).coach?).to be(false)
  end

  it 'rejects free users' do
    policy = described_class.new(create(:user, account_type: :free))

    expect(policy.coach?).to be(false)
    expect(policy.strava?).to be(false)
  end
end
