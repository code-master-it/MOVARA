# frozen_string_literal: true

require 'rails_helper'

RSpec.describe StravaDisconnectService do
  let(:user) do
    create(:user,
           strava_athlete_id: 123,
           strava_access_token: 'access',
           strava_refresh_token: 'refresh',
           strava_token_expires_at: 1.hour.from_now,
           strava_sync_status: 'failed',
           strava_sync_started_at: 2.hours.ago,
           strava_sync_finished_at: 1.hour.ago,
           strava_sync_error: 'Strava unavailable',
           strava_sync_imported_count: 4)
  end
  let(:api) { instance_double(StravaApiService, revoke: true) }
  let!(:strava_workout) { create(:running, user: user, strava_activity_id: 111_111) }
  let!(:manual_workout) { create(:running, user: user) }

  before do
    allow(StravaApiService).to receive(:new).with(user).and_return(api)
  end

  describe '#call' do
    it 'revokes the refresh token on Strava' do
      result = described_class.new(user).call

      expect(api).to have_received(:revoke).with('refresh', token_type_hint: 'refresh_token')
      expect(result.revoked).to be(true)
    end

    it 'revokes the access token when there is no refresh token' do
      user.update!(strava_refresh_token: nil)

      described_class.new(user).call

      expect(api).to have_received(:revoke).with('access', token_type_hint: 'access_token')
    end

    it 'revokes on Strava only after the local disconnect is saved' do
      credentials_at_revocation = nil
      allow(api).to receive(:revoke) do
        credentials_at_revocation = User.find(user.id).slice(:strava_athlete_id, :strava_refresh_token)
        true
      end

      described_class.new(user).call

      expect(credentials_at_revocation).to eq('strava_athlete_id' => nil, 'strava_refresh_token' => nil)
    end

    it 'clears the Strava credentials and synchronization state' do
      described_class.new(user).call

      expect(user.reload).to have_attributes(
        strava_athlete_id: nil,
        strava_access_token: nil,
        strava_refresh_token: nil,
        strava_token_expires_at: nil,
        strava_sync_status: 'idle',
        strava_sync_started_at: nil,
        strava_sync_finished_at: nil,
        strava_sync_error: nil,
        strava_sync_imported_count: 0
      )
    end

    it 'keeps the imported workouts by default' do
      result = described_class.new(user).call

      expect(user.workouts).to contain_exactly(strava_workout, manual_workout)
      expect(result.deleted_workouts).to eq(0)
    end

    it 'deletes only the workouts imported from Strava when requested' do
      result = described_class.new(user).call(delete_workouts: true)

      expect(user.workouts.reload).to contain_exactly(manual_workout)
      expect(result.deleted_workouts).to eq(1)
    end

    it 'does not delete Strava workouts from other users' do
      other_workout = create(:running, strava_activity_id: 111_111)

      described_class.new(user).call(delete_workouts: true)

      expect(Workout.exists?(other_workout.id)).to be(true)
    end

    it 'leaves Strava and the local data untouched when the local disconnect fails' do
      allow(user).to receive(:update!).and_raise(ActiveRecord::RecordInvalid.new(user))

      expect { described_class.new(user).call(delete_workouts: true) }.to raise_error(ActiveRecord::RecordInvalid)

      expect(api).not_to have_received(:revoke)
      expect(Workout.exists?(strava_workout.id)).to be(true)
      expect(User.find(user.id).strava_refresh_token).to eq('refresh')
    end

    it 'still disconnects locally when Strava revocation fails' do
      allow(api).to receive(:revoke).and_raise(StravaApiService::Error, 'Strava revocation failed (503)')

      result = described_class.new(user).call

      expect(result.revoked).to be(false)
      expect(user.reload.strava_access_token).to be_nil
    end

    it 'skips Strava when there is no token to revoke' do
      user.update!(strava_access_token: nil, strava_refresh_token: nil)

      result = described_class.new(user).call

      expect(api).not_to have_received(:revoke)
      expect(result.revoked).to be(true)
    end
  end
end
