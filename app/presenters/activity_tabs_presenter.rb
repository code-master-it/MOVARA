# frozen_string_literal: true

# The sports the dashboard progress chart offers as filters: those with records
# in the period, most recent first, plus the active sport.
class ActivityTabsPresenter
  def initialize(workout_charts, active_tab)
    @workout_charts = workout_charts
    @active_tab = active_tab.to_s.to_sym
  end

  def visible
    @visible ||= begin
      sports = sports_with_records.sort_by { |sport| -latest_workout_date(sport).jd }
      sports << active_tab if workout_charts.key?(active_tab) && sports.exclude?(active_tab)
      sports
    end
  end

  private

  attr_reader :workout_charts, :active_tab

  def sports_with_records
    workout_charts.select { |_sport, chart| chart[:data].any? }.keys
  end

  def latest_workout_date(sport)
    workout_charts[sport][:recent].first.workout_date
  end
end
