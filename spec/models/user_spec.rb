# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  describe 'premium trial' do
    let(:user) { create(:user, account_type: :free) }

    it 'grants premium features for one calendar month without changing the account type' do
      travel_to Time.zone.local(2026, 1, 31, 12) do
        expect(user.activate_premium_trial).to be(true)
        expect(user.premium_trial_ends_at).to eq(Time.zone.local(2026, 2, 28, 12))
        expect(user.account_type).to eq('free')
        expect(user.effective_account_type).to eq('premium')
        expect(user.premium_access?).to be(true)
        expect(user.coach_access?).to be(true)
        expect(user.strava_access?).to be(true)
      end
    end

    it 'ends access at the exact expiration time and cannot be restarted' do
      user.activate_premium_trial
      ends_at = user.premium_trial_ends_at

      travel_to ends_at, with_usec: true do
        expect(user.premium_trial_active?).to be(false)
        expect(user.premium_access?).to be(false)
        expect(user.coach_access?).to be(false)
        expect(user.strava_access?).to be(false)
        expect(user.effective_account_type).to eq('free')
        expect(user.activate_premium_trial).to be(false)
        expect(user.reload.premium_trial_ends_at).to eq(ends_at)
      end
    end

    it 'does not restart an active trial even from a stale user instance' do
      stale_user = described_class.find(user.id)
      expect(user.activate_premium_trial).to be(true)
      expect(stale_user.activate_premium_trial).to be(false)
      expect(user.reload.premium_trial_ends_at).to eq(stale_user.reload.premium_trial_ends_at)
    end

    it 'does not allow paid or professional accounts to start a trial' do
      premium = create(:user, account_type: :premium)
      expect(premium.activate_premium_trial).to be(false)
      expect(premium.premium_trial_started_at).to be_nil
    end

    it 'preserves paid access after a previous trial expires' do
      user.activate_premium_trial
      ends_at = user.premium_trial_ends_at
      user.update!(account_type: :premium)

      travel_to ends_at, with_usec: true do
        expect(user.premium_access?).to be(true)
        expect(user.coach_access?).to be(true)
      end
    end
  end

  describe 'relations' do
    subject(:user) { described_class.new }

    it { is_expected.to have_many(:diets).dependent(:destroy) }
    it { is_expected.to have_many(:meal_diaries).dependent(:destroy) }
    it { is_expected.to have_many(:weights).dependent(:destroy) }
    it { is_expected.to have_many(:workouts).dependent(:destroy) }

    it do
      expect(user).to have_many(:context_chat_messages)
        .class_name('ChatMessage')
        .with_foreign_key(:context_user_id)
        .dependent(:delete_all)
    end
  end

  describe 'validations' do
    let!(:user) { create(:user) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:email).ignoring_case_sensitivity }
  end

  describe 'unit preferences' do
    let(:user) { build(:user, height: 1.75, height_unit: Units::HEIGHTS::FT) }

    it 'stores height directly with its own unit' do
      expect(user.height).to eq(1.75)
      expect(user.height_unit).to eq(Units::HEIGHTS::FT)
    end

    it 'validates accepted unit values' do
      user.weight_unit = 'stones'
      expect(user).not_to be_valid
      expect(user.errors[:weight_unit]).to be_present

      user.weight_unit = Units::WEIGHTS::KG
      user.height_unit = Units::HEIGHTS::CM
      expect(user).to be_valid
    end

    it 'accepts height in feet and inches' do
      user.height = %(5'9")
      user.validate

      expect(user.height).to eq(5.75)
    end

    it 'rejects a height in feet that cannot be read' do
      user.height = 'tall'

      expect(user).not_to be_valid
      expect(user.errors[:height]).to be_present
    end

    it 'does not read feet and inches for other units' do
      user.assign_attributes(height_unit: Units::HEIGHTS::M, height: %(5'9"))

      expect(user).not_to be_valid
    end
  end

  describe 'workout helpers' do
    let(:user) { create(:user) }

    it 'defines singular and plural methods for each workout type' do
      WorkoutType::MAPPING.each_key do |workout_type|
        expect(user).to respond_to(workout_type)
        expect(user).to respond_to(workout_type.to_s.pluralize)
      end
    end

    it 'returns workouts filtered by type' do
      create(:running, user: user)
      create(:running, user: user)
      create(:cycling, user: user)

      expect(user.runnings.count).to eq(2)
      expect(user.cyclings.count).to eq(1)
    end
  end

  describe 'Strava token encryption' do
    let(:user) { create(:user) }

    it 'exposes the decrypted access and refresh tokens' do
      user.update!(strava_access_token: 'access-secret', strava_refresh_token: 'refresh-secret')

      expect(user.strava_access_token).to eq('access-secret')
      expect(user.strava_refresh_token).to eq('refresh-secret')
    end

    it 'does not store Strava tokens as plaintext in the database' do
      user.update!(strava_access_token: 'access-secret', strava_refresh_token: 'refresh-secret')

      stored_tokens = ActiveRecord::Base.connection.select_one(
        'SELECT strava_access_token, strava_refresh_token FROM users WHERE id = $1',
        'strava tokens',
        [ActiveRecord::Relation::QueryAttribute.new(
          'id', user.id, ActiveRecord::Type::BigInteger.new
        )]
      )

      expect(stored_tokens['strava_access_token']).not_to eq('access-secret')
      expect(stored_tokens['strava_refresh_token']).not_to eq('refresh-secret')
    end
  end

  describe 'Strava synchronization state' do
    let(:user) { create(:user) }

    it 'starts synchronization when idle' do
      expect(user.start_strava_sync?).to be(true)
      expect(user.reload.strava_sync_status).to eq('syncing')
    end

    it 'does not start synchronization while another job is active' do
      user.update!(strava_sync_status: 'syncing', strava_sync_started_at: 1.minute.ago)

      expect(user.start_strava_sync?).to be(false)
      expect(user.reload.strava_sync_status).to eq('syncing')
    end

    it 'expires stale synchronization' do
      user.update!(strava_sync_status: 'syncing', strava_sync_started_at: 16.minutes.ago)

      user.expire_stale_strava_sync!

      expect(user.reload.strava_sync_status).to eq('failed')
      expect(user.strava_sync_error).to eq('Strava synchronization timed out')
    end

    it 'does not expire idle synchronization' do
      user.update!(strava_sync_status: 'idle', strava_sync_started_at: nil)

      expect { user.expire_stale_strava_sync! }.not_to(change { user.reload.strava_sync_status })
    end

    it 'does not expire a recent synchronization' do
      user.update!(strava_sync_status: 'syncing', strava_sync_started_at: 5.minutes.ago)

      expect { user.expire_stale_strava_sync! }.not_to(change { user.reload.strava_sync_status })
      expect(user.strava_sync_active?).to be(true)
    end

    it 'reports no active synchronization when idle or expired' do
      expect(user.strava_sync_active?).to be(false)

      user.update!(strava_sync_status: 'syncing', strava_sync_started_at: 16.minutes.ago)
      expect(user.strava_sync_active?).to be(false)
    end

    it 'marks synchronization state for a new attempt' do
      user.update!(strava_sync_status: 'failed', strava_sync_started_at: 1.hour.ago,
                   strava_sync_finished_at: 30.minutes.ago, strava_sync_error: 'old error')

      user.mark_strava_syncing!

      expect(user.reload.strava_sync_status).to eq('syncing')
      expect(user.strava_sync_finished_at).to be_nil
      expect(user.strava_sync_error).to be_nil
    end
  end

  describe 'professional and streak helpers' do
    it 'validates nutritionist and physical educator credentials' do
      nutritionist = build(:user, account_type: :professional, professional_type: :nutritionist,
                                  country_code: 'BR', professional_credential: 'CRN',
                                  professional_registration_number: '123')
      educator = build(:user, account_type: :professional, professional_type: :physical_educator,
                              country_code: 'BR', professional_credential: 'CREF',
                              professional_registration_number: '456')

      expect(nutritionist.valid_nutritionist?).to be(true)
      expect(educator.valid_physical_educator?).to be(true)
    end

    it 'rejects professionals with missing or inconsistent credentials' do
      nutritionist = build(:user, account_type: :professional, professional_type: :nutritionist,
                                  country_code: nil, professional_credential: nil,
                                  professional_registration_number: nil)

      expect(nutritionist.valid_nutritionist?).to be(false)
      expect(nutritionist.professional_credentials_present?).to be(false)
    end

    it 'exposes the meal diary streak presenter' do
      user = create(:user)
      create(:meal_diary, user: user, diary_date: Date.current)

      expect(user.meal_diary_streak.streak_weeks).to eq(1)
      expect(user.meal_diary_streak.total_weeks).to eq(1)
    end

    it 'returns the most recent workout plan' do
      user = create(:user)
      older = create(:workout_plan, user: user, start_date: 2.weeks.ago.to_date,
                                    end_date: 1.week.ago.to_date)
      latest = create(:workout_plan, user: user, start_date: Date.current,
                                     end_date: 4.weeks.from_now.to_date)

      expect(user.current_workout_plan).to eq(latest)
      expect(user.current_workout_plan).not_to eq(older)
    end
  end
end
