# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PremiumFeaturePolicy do
  it 'allows premium, professional and admin users to access coach and Strava' do
    premium = create(:user, account_type: :premium)
    professional = create(:user, account_type: :professional, professional_type: :nutritionist,
                                 country_code: 'BR', professional_credential: 'CRN',
                                 professional_registration_number: '123')
    admin = create(:user, account_type: :admin)

    [premium, professional, admin].each do |user|
      policy = described_class.new(user)

      expect(policy.coach?).to be(true)
      expect(policy.strava?).to be(true)
    end
  end

  it 'rejects free users' do
    policy = described_class.new(create(:user, account_type: :free))

    expect(policy.coach?).to be(false)
    expect(policy.strava?).to be(false)
  end
end
