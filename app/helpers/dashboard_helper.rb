# frozen_string_literal: true

module DashboardHelper
  WEIGHT_SERIES_COLOR = '#10b981'
  # Terracotta: training as a whole (the Training card, the chart bars for all activity)
  ALL_ACTIVITY_COLOR = '#e34b26'
  BMI_SCALE_MIN = 15.0
  BMI_SCALE_MAX = 40.0

  def weight_series_color
    WEIGHT_SERIES_COLOR
  end

  # Position (0-100) of a BMI value on the dashboard's 15-40 scale.
  def bmi_scale_position(bmi)
    ((bmi - BMI_SCALE_MIN) / (BMI_SCALE_MAX - BMI_SCALE_MIN) * 100).clamp(0, 100).round(1)
  end

  def dashboard_period_link_data(period_in_days, active_period)
    { active: period_in_days == active_period, turbo_frame: 'main', turbo_action: 'advance' }
  end
end
