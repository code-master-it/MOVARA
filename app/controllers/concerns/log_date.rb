# frozen_string_literal: true

# Log forms opened for a given day (the dashboard week) carry ?date=YYYY-MM-DD.
# Only today or an earlier day counts; anything else leaves the form on today.
module LogDate
  extend ActiveSupport::Concern

  private

  def requested_log_date
    date = Date.iso8601(params[:date].to_s)
    date if date <= Date.current
  rescue Date::Error
    nil
  end
end
