# frozen_string_literal: true

# Chart period, active tab and week requested on the dashboard, limited to supported values.
class DashboardFilters
  PERIODS = [30, 60, 90].freeze
  DEFAULT_PERIOD = 30
  DEFAULT_TAB = 'weight'

  def initialize(params)
    @params = params
  end

  def period_in_days
    period = params[:period_in_days].to_i
    PERIODS.include?(period) ? period : DEFAULT_PERIOD
  end

  def active_tab
    tab = params[:active_tab].to_s
    tab == DEFAULT_TAB || WorkoutType::MAPPING.key?(tab.to_sym) ? tab : DEFAULT_TAB
  end

  # Monday of the week shown in the week grid: the requested one, never past the current week.
  def week_start(today = Date.current)
    current = today.beginning_of_week
    requested = Date.iso8601(params[:week].to_s).beginning_of_week
    [requested, current].min
  rescue Date::Error
    current
  end

  private

  attr_reader :params
end
