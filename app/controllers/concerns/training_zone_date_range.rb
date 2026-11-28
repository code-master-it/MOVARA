# frozen_string_literal: true

module TrainingZoneDateRange
  extend ActiveSupport::Concern

  private

  def assign_date_range
    assign_explicit_dates if explicit_dates?
    assign_period_range if quick_period?
    assign_default_range if no_date_params?
    normalize_date_range
  end

  def explicit_dates?
    params[:start_date].present? || params[:end_date].present?
  end

  def quick_period?
    !explicit_dates? && params[:period_in_days].present?
  end

  def no_date_params?
    !explicit_dates? && params[:period_in_days].blank?
  end

  def assign_explicit_dates
    @start_date = parse_date(params[:start_date], 6.days.ago.to_date)
    @end_date = parse_date(params[:end_date], Date.current)
  end

  def assign_period_range
    period = params[:period_in_days].to_i.clamp(1, 365)
    @end_date = Date.current
    @start_date = (period - 1).days.ago.to_date
  end

  def assign_default_range
    @start_date = 6.days.ago.to_date
    @end_date = Date.current
  end

  def normalize_date_range
    @end_date = [@end_date, Date.current].min
    @start_date = [@start_date, @end_date].min
    @period_in_days = (@end_date - @start_date).to_i + 1
  end

  def parse_date(value, fallback)
    Date.parse(value)
  rescue ArgumentError, TypeError
    fallback
  end
end
