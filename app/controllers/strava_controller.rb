# frozen_string_literal: true

class StravaController < ApplicationController
  before_action :authenticate_user!
  before_action :authorize_strava!

  def connect
    redirect_to strava_service.authorization_url(strava_callback_url), allow_other_host: true
  end

  def callback
    strava_service.exchange_code(params.require(:code))
    redirect_to workouts_path, notice: t('strava.connected')
  rescue ActionController::ParameterMissing, StravaApiService::Error => e
    redirect_to workouts_path, alert: t('strava.connect_error', message: e.message)
  end

  def sync
    return already_syncing unless current_user.start_strava_sync?

    perform_strava_sync
  end

  def perform_strava_sync
    imported = StravaActivitySyncService.new(current_user).sync
    mark_strava_synced(imported)
    redirect_to workouts_path, notice: t('strava.sync_success', count: imported)
  rescue StandardError => e
    mark_strava_failed(e)
  end

  def already_syncing
    redirect_to workouts_path, alert: t('strava.already_syncing')
  end

  def mark_strava_synced(imported)
    current_user.update!(
      strava_sync_status: 'synced',
      strava_sync_finished_at: Time.current,
      strava_sync_imported_count: imported,
      strava_sync_error: nil
    )
  end

  def mark_strava_failed(error)
    current_user.update!(
      strava_sync_status: 'failed',
      strava_sync_finished_at: Time.current,
      strava_sync_error: error.message
    )
    redirect_to workouts_path, alert: t('strava.sync_error', message: error.message)
  end

  def status
    current_user.expire_stale_strava_sync!

    render json: {
      status: current_user.strava_sync_status,
      imported_count: current_user.strava_sync_imported_count,
      error: current_user.strava_sync_error,
      finished_at: current_user.strava_sync_finished_at
    }
  end

  def disconnect
    result = StravaDisconnectService.new(current_user).call(delete_workouts: delete_strava_workouts?)

    flash[:alert] = t('strava.revoke_error') unless result.revoked
    redirect_to workouts_path, notice: disconnect_notice(result)
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.error("Strava disconnect failed for user #{current_user.id}: #{error.message}")
    redirect_to workouts_path, alert: t('strava.disconnect_error')
  end

  private

  def delete_strava_workouts?
    ActiveModel::Type::Boolean.new.cast(params[:delete_workouts])
  end

  def disconnect_notice(result)
    return t('strava.disconnected') if result.deleted_workouts.zero?

    t('strava.disconnected_and_deleted', count: result.deleted_workouts)
  end

  def authorize_strava!
    return if PremiumFeaturePolicy.new(current_user).strava?

    redirect_to plans_path, alert: I18n.t('premium.strava_required')
  end

  def strava_service
    StravaApiService.new(current_user)
  end
end
