# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkoutsHelper, type: :helper do
  let(:user) { build(:user, weight_unit: Units::WEIGHTS::KG, distance_unit: Units::DISTANCES::KM) }

  before do
    signed_in_user = user
    helper.define_singleton_method(:current_user) { signed_in_user }
  end

  describe 'DETAIL_FIELDS' do
    it 'covers every sport with details, and only those' do
      expect(described_class::DETAIL_FIELDS.keys).to match_array(WorkoutType::MAPPING.keys - [:other])
    end

    it 'names attributes each sport stores' do
      described_class::DETAIL_FIELDS.each do |sport, fields|
        details = "Details::#{sport.to_s.camelize}".constantize.new

        expect(fields.map { |field| field[:attribute] }).to all(satisfy { |attribute| details.respond_to?(attribute) })
      end
    end

    it 'has a label for every field' do
      attributes = described_class::DETAIL_FIELDS.values.flatten.pluck(:attribute)

      expect(attributes.map { |attribute| I18n.t("workout.form.fields.#{attribute}", raise: true) }).to all(be_present)
    end
  end

  describe '#workout_detail_target' do
    it 'names the Stimulus target for a sport' do
      expect(helper.workout_detail_target(:martial_arts)).to eq('martialArtsFields')
    end
  end

  describe '#workout_style_options' do
    it 'pairs a readable name with each style' do
      expect(helper.workout_style_options(%w[muay_thai yin])).to eq([['Muay Thai', 'muay_thai'], %w[Yin yin]])
    end
  end

  describe '#workout_highlight_header' do
    it 'names the column after the filtered sport' do
      expect(helper.workout_highlight_header(nil)).to eq(I18n.t('workout.highlights'))
      expect(helper.workout_highlight_header(:cycling)).to eq(I18n.t('workout.distance_label'))
      expect(helper.workout_highlight_header(:soccer)).to eq(I18n.t('workout.details.goals'))
      expect(helper.workout_highlight_header(:yoga)).to eq(I18n.t('workout.details.style'))
    end
  end

  describe '#workout_highlight' do
    it 'shows distance and pace for running' do
      workout = build(:running, distance: 5.2, duration: 30)

      expect(helper.workout_highlight(workout)).to eq(['5.2 km', %(5'46"/km)])
    end

    it 'shows distance and steps for walking' do
      workout = build(:walking, distance: 4, details: { steps: 5400 })

      expect(helper.workout_highlight(workout)).to eq(['4 km', '5,400 steps'])
    end

    it 'shows distance and speed for cycling' do
      workout = build(:cycling, distance: 20, duration: 48)

      expect(helper.workout_highlight(workout)).to eq(['20 km', '25 km/h'])
    end

    it 'shows distance and laps for swimming' do
      workout = build(:swimming, distance: 1, details: { laps: 1 })

      expect(helper.workout_highlight(workout)).to eq(['1 km', '1 lap'])
    end

    it 'counts exercises and converts the volume for weightlifting' do
      workout = build(:weightlifting, weight_unit: Units::WEIGHTS::LBS, details: { exercises_count: 7, volume: 9000.5 })

      expect(helper.workout_highlight(workout)).to eq(['7 exercises', '4082.56 kg'])
    end

    it 'shows the style for yoga and style and belt for martial arts' do
      expect(helper.workout_highlight(build(:yoga, details: { style: 'hatha' }))).to eq(['Hatha', nil])
      expect(helper.workout_highlight(build(:martial_arts, details: { style: 'judo', belt: 'Blue' })))
        .to eq(%w[Judo Blue])
    end

    it 'counts goals, points and rebounds' do
      expect(helper.workout_highlight(build(:soccer, details: { goals: 2, position: 'Forward' })))
        .to eq(['2 goals', 'Forward'])
      expect(helper.workout_highlight(build(:basketball, details: { points: 1, rebounds: 8 })))
        .to eq(['1 point', '8 rebounds'])
    end

    it 'shows the tennis set score, or nothing without sets' do
      expect(helper.workout_highlight(build(:tennis, details: { sets_won: 2 }))).to eq(['Sets 2–0', nil])
      expect(helper.workout_highlight(build(:tennis, details: {}))).to eq([nil, nil])
    end

    it 'has no highlight for other workouts' do
      expect(helper.workout_highlight(build(:workout))).to eq([nil, nil])
    end
  end
end
