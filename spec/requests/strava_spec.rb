# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/strava', type: :request do
  let(:user) { create(:user, account_type: :premium) }

  before do
    sign_in user
  end

  describe 'GET /strava/connect' do
    it 'redirects to the Strava authorization URL' do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRAVA_CLIENT_ID').and_return('123')

      get strava_connect_path

      expect(response).to redirect_to(%r{https://www\.strava\.com/oauth/authorize})
    end
  end

  describe 'GET /strava/callback' do
    it 'stores the authorization and redirects to workouts' do
      service = instance_double(StravaApiService)
      allow(StravaApiService).to receive(:new).with(user).and_return(service)
      allow(service).to receive(:exchange_code).with('valid-code').and_return('access')

      get strava_callback_path, params: { code: 'valid-code' }

      expect(response).to redirect_to(workouts_path)
      expect(flash[:notice]).to eq(I18n.t('strava.connected'))
    end

    it 'shows an alert when the authorization is rejected' do
      get strava_callback_path

      expect(response).to redirect_to(workouts_path)
      expect(flash[:alert]).to include(I18n.t('strava.connect_error', message: ''))
    end

    it 'shows an alert when Strava rejects the token exchange' do
      service = instance_double(StravaApiService)
      allow(StravaApiService).to receive(:new).with(user).and_return(service)
      allow(service).to receive(:exchange_code).and_raise(StravaApiService::Error, 'Invalid code')

      get strava_callback_path, params: { code: 'bad-code' }

      expect(response).to redirect_to(workouts_path)
      expect(flash[:alert]).to include('Invalid code')
    end
  end

  describe 'POST /strava/sync' do
    it 'runs synchronization directly and redirects after completion' do
      sync_service = instance_double(StravaActivitySyncService, sync: 3)
      allow(StravaActivitySyncService).to receive(:new).with(user).and_return(sync_service)

      post strava_sync_path

      expect(StravaActivitySyncService).to have_received(:new).with(user)
      expect(response).to redirect_to(workouts_path)
      expect(flash[:notice]).to eq(I18n.t('strava.sync_success', count: 3))
      expect(user.reload).to have_attributes(strava_sync_status: 'synced', strava_sync_imported_count: 3)
    end

    it 'does not run a second sync while synchronization is active' do
      user.update!(strava_sync_status: 'syncing', strava_sync_started_at: 1.minute.ago)
      allow(StravaActivitySyncService).to receive(:new)

      post strava_sync_path

      expect(StravaActivitySyncService).not_to have_received(:new)
      expect(response).to redirect_to(workouts_path)
      expect(flash[:alert]).to eq(I18n.t('strava.already_syncing'))
    end

    it 'redirects with an alert when direct synchronization fails' do
      sync_service = instance_double(StravaActivitySyncService)
      allow(StravaActivitySyncService).to receive(:new).with(user).and_return(sync_service)
      allow(sync_service).to receive(:sync).and_raise(StravaApiService::Error, 'Strava unavailable')

      post strava_sync_path

      expect(response).to redirect_to(workouts_path)
      expect(flash[:alert]).to include('Strava unavailable')
      expect(user.reload.strava_sync_status).to eq('failed')
    end
  end

  describe 'GET /strava/status' do
    it 'returns failed and removes syncing status after timeout' do
      user.update!(strava_sync_status: 'syncing', strava_sync_started_at: 16.minutes.ago)

      get strava_status_path

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['status']).to eq('failed')
      expect(response.parsed_body['error']).to eq('Strava synchronization timed out')
    end

    it 'returns the synchronization status' do
      user.update!(strava_sync_status: 'synced', strava_sync_imported_count: 3)

      get strava_status_path

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to include(
        'status' => 'synced',
        'imported_count' => 3
      )
    end
  end

  describe 'DELETE /strava/disconnect' do
    let(:api) { instance_double(StravaApiService, revoke: true) }

    before do
      user.update!(
        strava_athlete_id: 123,
        strava_access_token: 'access',
        strava_refresh_token: 'refresh',
        strava_token_expires_at: 1.hour.from_now,
        strava_sync_status: 'synced',
        strava_sync_imported_count: 2
      )
      create(:running, user: user, strava_activity_id: 111_111)
      create(:running, user: user, strava_activity_id: 222_222)
      create(:running, user: user)
      allow(StravaApiService).to receive(:new).with(user).and_return(api)
    end

    it 'revokes Strava access, clears the connection and keeps workouts' do
      delete strava_disconnect_path

      expect(api).to have_received(:revoke).with('refresh', token_type_hint: 'refresh_token')
      expect(response).to redirect_to(workouts_path)
      expect(flash[:notice]).to eq(I18n.t('strava.disconnected'))
      expect(flash[:alert]).to be_nil
      expect(user.reload).to have_attributes(
        strava_athlete_id: nil,
        strava_access_token: nil,
        strava_sync_status: 'idle',
        strava_sync_imported_count: 0
      )
      expect(user.workouts.count).to eq(3)
    end

    it 'allows a free user to disconnect after premium access ends' do
      user.update!(account_type: :free)
      get workouts_path
      expect(response.body).to include(I18n.t('strava.disconnect_dialog.confirm'))
      expect(response.body).not_to include(I18n.t('strava.sync'))

      delete strava_disconnect_path

      expect(response).to redirect_to(workouts_path)
      expect(api).to have_received(:revoke).with('refresh', token_type_hint: 'refresh_token')
      expect(user.reload.strava_access_token).to be_nil
    end

    it 'keeps imported workouts when the user chooses to keep them' do
      delete strava_disconnect_path, params: { delete_workouts: 'false' }

      expect(user.workouts.from_strava.count).to eq(2)
    end

    it 'deletes imported workouts when the user chooses to delete them' do
      delete strava_disconnect_path, params: { delete_workouts: 'true' }

      expect(flash[:notice]).to eq(I18n.t('strava.disconnected_and_deleted', count: 2))
      expect(user.workouts.from_strava.count).to eq(0)
      expect(user.workouts.count).to eq(1)
    end

    it 'disconnects locally and warns the user when Strava revocation fails' do
      allow(api).to receive(:revoke).and_raise(StravaApiService::Error, 'Strava revocation failed (503)')

      delete strava_disconnect_path

      expect(response).to redirect_to(workouts_path)
      expect(flash[:notice]).to eq(I18n.t('strava.disconnected'))
      expect(flash[:alert]).to eq(I18n.t('strava.revoke_error'))
      expect(user.reload.strava_access_token).to be_nil
    end

    it 'keeps the connection and warns the user when the local disconnect fails' do
      service = instance_double(StravaDisconnectService)
      allow(StravaDisconnectService).to receive(:new).and_return(service)
      allow(service).to receive(:call).and_raise(ActiveRecord::RecordInvalid)

      delete strava_disconnect_path, params: { delete_workouts: 'true' }

      expect(response).to redirect_to(workouts_path)
      expect(flash[:alert]).to eq(I18n.t('strava.disconnect_error'))
      expect(flash[:notice]).to be_nil
      expect(user.reload.strava_athlete_id).to eq(123)
      expect(user.workouts.from_strava.count).to eq(2)
    end
  end
end
