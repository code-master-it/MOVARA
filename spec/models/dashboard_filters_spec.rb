# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DashboardFilters do
  def filters(params)
    described_class.new(ActionController::Parameters.new(params))
  end

  describe '#period_in_days' do
    it 'accepts the supported periods' do
      expect(filters(period_in_days: '90').period_in_days).to eq(90)
    end

    it 'falls back to 30 days for missing or unsupported values' do
      expect(filters({}).period_in_days).to eq(30)
      expect(filters(period_in_days: 'abc').period_in_days).to eq(30)
      expect(filters(period_in_days: '45').period_in_days).to eq(30)
    end
  end

  describe '#active_tab' do
    it 'accepts weight and workout types' do
      expect(filters(active_tab: 'weight').active_tab).to eq('weight')
      expect(filters(active_tab: 'cycling').active_tab).to eq('cycling')
    end

    it 'falls back to weight for unknown tabs' do
      expect(filters({}).active_tab).to eq('weight')
      expect(filters(active_tab: 'chess').active_tab).to eq('weight')
    end
  end

  describe '#week_start' do
    let(:today) { Date.new(2026, 12, 9) } # a Wednesday

    it 'starts on the Monday of the requested week' do
      expect(filters(week: '2026-11-26').week_start(today)).to eq(Date.new(2026, 11, 23))
    end

    it 'never goes past the current week' do
      expect(filters(week: '2027-01-04').week_start(today)).to eq(Date.new(2026, 12, 7))
    end

    it 'falls back to the current week for missing or invalid dates' do
      expect(filters({}).week_start(today)).to eq(Date.new(2026, 12, 7))
      expect(filters(week: 'last-week').week_start(today)).to eq(Date.new(2026, 12, 7))
    end
  end
end
