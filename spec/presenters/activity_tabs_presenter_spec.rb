# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ActivityTabsPresenter do
  let(:user) { create(:user) }
  let(:charts) { WorkoutQuery.chart_data(user, 30) }

  before do
    create(:running, user: user, workout_date: 5.days.ago.to_date, duration: 30)
    create(:cycling, user: user, workout_date: 1.day.ago.to_date, duration: 45)
  end

  it 'shows sports with records, most recent first' do
    expect(described_class.new(charts, 'weight').visible).to eq(%i[cycling running])
  end

  it 'keeps the active sport visible even without records' do
    expect(described_class.new(charts, 'tennis').visible).to eq(%i[cycling running tennis])
  end
end
