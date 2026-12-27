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

  # The local disconnect runs first. When it fails, Strava is left untouched and the
  # error reaches the caller, so the user stays connected on both sides.
  def call(delete_workouts: false)
    token, token_type_hint = revocable_token
    deleted_workouts = disconnect_locally(delete_workouts:)

    Result.new(revoked: revoke_on_strava(token, token_type_hint), deleted_workouts:)
  end

  private

  # Read before the local reset clears the credentials. The refresh token comes first:
  # it outlives the access token, and revoking it revokes the access tokens too.
  def revocable_token
    return [@user.strava_refresh_token, 'refresh_token'] if @user.strava_refresh_token.present?

    [@user.strava_access_token, 'access_token']
  end

  def disconnect_locally(delete_workouts:)
    @user.transaction do
      deleted_workouts = delete_workouts ? @user.workouts.from_strava.destroy_all.size : 0
      @user.update!(CLEARED_ATTRIBUTES)
      deleted_workouts
    end
  end

  # Best effort: the user is already disconnected locally, so a Strava failure only
  # means asking them to remove MOVENTIA in their Strava settings.
  def revoke_on_strava(token, token_type_hint)
    return true if token.blank?

    StravaApiService.new(@user).revoke(token, token_type_hint:)
    true
  rescue StandardError => e
    Rails.logger.warn("Strava revocation failed for user #{@user.id}: #{e.message}")
    false
  end
end
