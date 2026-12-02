# frozen_string_literal: true

class StravaDisconnectService
  Result = Data.define(:revoked, :deleted_workouts)

  CLEARED_ATTRIBUTES = {
    strava_athlete_id: nil,
    strava_access_token: nil,
    strava_refresh_token: nil,
    strava_token_expires_at: nil,
    strava_sync_status: 'idle',
    strava_sync_started_at: nil,
    strava_sync_finished_at: nil,
    strava_sync_error: nil,
    strava_sync_imported_count: 0
  }.freeze

  def initialize(user)
    @user = user
  end

  def call(delete_workouts: false)
    revoked = revoke_access
    deleted_workouts = 0

    @user.transaction do
      deleted_workouts = @user.workouts.from_strava.destroy_all.size if delete_workouts
      @user.update!(CLEARED_ATTRIBUTES)
    end

    Result.new(revoked:, deleted_workouts:)
  end

  private

  # Best effort: the local disconnect must still happen when Strava is unreachable
  # or the token was already revoked on Strava's side.
  def revoke_access
    return true if @user.strava_access_token.blank? && @user.strava_refresh_token.blank?

    StravaApiService.new(@user).deauthorize
    true
  rescue StandardError => e
    Rails.logger.warn("Strava deauthorization failed for user #{@user.id}: #{e.message}")
    false
  end
end
