# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WeightLogPresenter do
  let(:user) { create(:user) }

  def weigh_in(value, days_ago, unit = Units::WEIGHTS::KG)
    create(:weight, user: user, value: value, weight_unit: unit, weight_date: Date.current - days_ago)
  end

  it 'pairs each weigh-in with the change since the one before it' do
    newest = weigh_in(71.6, 0)
    middle = weigh_in(72.4, 3)
    oldest = weigh_in(72.4, 7)

    entries = described_class.new([newest, middle, oldest], previous: nil, unit: Units::WEIGHTS::KG).entries

    expect(entries.map(&:weight)).to eq([newest, middle, oldest])
    expect(entries.map(&:change)).to eq([-0.8, 0.0, nil])
  end

  it 'uses the entry before the page for the last row' do
    newest = weigh_in(70, 0)
    previous = weigh_in(71.25, 5)

    entries = described_class.new([newest], previous: previous, unit: Units::WEIGHTS::KG).entries

    expect(entries.sole.change).to eq(-1.25)
  end

  it 'compares weigh-ins saved in different units in the preferred unit' do
    newest = weigh_in(70, 0)
    older = weigh_in(154.32, 4, Units::WEIGHTS::LBS)

    entries = described_class.new([newest, older], previous: nil, unit: Units::WEIGHTS::KG).entries

    expect(entries.map(&:value)).to eq([70.0, 70.0])
    expect(entries.first.change).to eq(0.0)
  end
end
