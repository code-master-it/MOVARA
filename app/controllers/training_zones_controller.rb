# frozen_string_literal: true

class TrainingZonesController < ApplicationController
  before_action :authenticate_user!
  helper_method :zones_for_view
  include TrainingZoneDateRange

  ZONES = [
    { number: 1, name: :recovery, color: '#22c55e' },
    { number: 2, name: :aerobic, color: '#3b82f6' },
    { number: 3, name: :tempo, color: '#f59e0b' },
    { number: 4, name: :threshold, color: '#f97316' },
    { number: 5, name: :maximum, color: '#ef4444' }
  ].freeze

  def index
    @selected_type = params[:type].presence
    assign_date_range
    assign_zone_data
  end

  def update
    return redirect_to_zones if current_user.update(zone_params)

    assign_zone_form_data
    render :index, status: :unprocessable_content
  end

  private

  def assign_zone_form_data
    @selected_type = params[:type].presence
    assign_date_range
    assign_zone_data
  end

  def assign_zone_data
    @recent_workouts = recent_workouts
    @zone_counts = zone_counts
    @predominant_zone_number = predominant_zone_number
    @predominant_zone = zones.find { |zone| zone[:number] == @predominant_zone_number }
    @heart_rate_chart = heart_rate_chart
  end

  def redirect_to_zones
    redirect_to training_zones_path(zone_redirect_params), notice: t('training_zones.saved')
  end

  def zone_redirect_params
    params.permit(:type, :start_date, :end_date, :period_in_days).to_h.symbolize_keys
  end

  def zones
    ZONES.map do |zone|
      limits = current_user.training_zones.fetch(zone[:number])
      zone.merge(limits)
    end
  end

  def zones_for_view
    zones
  end

  def recent_workouts
    workouts = current_user.workouts
                           .where(workout_date: @start_date..@end_date)
                           .where.not(average_heart_rate: nil)
    workouts = workouts.where(workout_type: @selected_type) if @selected_type
    workouts.order(workout_date: :desc)
  end

  def zone_counts
    counts = @recent_workouts.group_by { |workout| current_user.training_zone_for(workout.average_heart_rate) }
                             .transform_values(&:count)
    zones.to_h { |zone| [zone[:number], counts.fetch(zone[:number], 0)] }
  end

  def predominant_zone_number
    number, count = @zone_counts.max_by { |_number, zone_count| zone_count }
    count.positive? ? number : nil
  end

  def zone_for(bpm)
    current_user.training_zone_for(bpm)
  end

  def zone_params
    params.expect(user: %i[zone_1_max zone_2_max zone_3_max zone_4_max])
  end

  def heart_rate_chart
    values_by_date = @recent_workouts.group_by(&:workout_date).transform_values do |workouts|
      workouts.sum(&:average_heart_rate).to_f / workouts.size
    end

    values_by_date.sort_by { |date, _value| date }.to_h do |date, value|
      [date.strftime('%b %d'), value.round]
    end
  end
end
