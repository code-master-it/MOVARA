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
  let(:api) { instance_double(StravaApiService, deauthorize: { 'access_token' => 'access' }) }
  let!(:strava_workout) { create(:running, user: user, strava_activity_id: 111_111) }
  let!(:manual_workout) { create(:running, user: user) }

  before do
    allow(StravaApiService).to receive(:new).with(user).and_return(api)
  end

  describe '#call' do
    it 'revokes the access on Strava' do
      result = described_class.new(user).call

      expect(api).to have_received(:deauthorize)
      expect(result.revoked).to be(true)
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

    it 'still disconnects locally when Strava revocation fails' do
      allow(api).to receive(:deauthorize).and_raise(StravaApiService::Error, 'Authorization Error')

      result = described_class.new(user).call

      expect(result.revoked).to be(false)
      expect(user.reload.strava_access_token).to be_nil
    end

    it 'skips Strava when there is no token to revoke' do
      user.update!(strava_access_token: nil, strava_refresh_token: nil)

      result = described_class.new(user).call

      expect(api).not_to have_received(:deauthorize)
      expect(result.revoked).to be(true)
    end
  end
end
