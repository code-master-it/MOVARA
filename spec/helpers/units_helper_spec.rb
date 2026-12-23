# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UnitsHelper, type: :helper do
  let(:user) { build(:user, weight_unit: Units::WEIGHTS::KG, distance_unit: Units::DISTANCES::KM) }

  before do
    signed_in_user = user
    helper.define_singleton_method(:current_user) { signed_in_user }
  end

  describe '#weight_in_preferred_unit' do
    it 'converts to the preferred unit' do
      expect(helper.weight_in_preferred_unit(154.32, Units::WEIGHTS::LBS)).to eq('70 kg')
    end

    it 'keeps decimals that matter' do
      expect(helper.weight_in_preferred_unit(72.35, Units::WEIGHTS::KG)).to eq('72.35 kg')
    end

    it 'shows a dash without a value' do
      expect(helper.weight_in_preferred_unit(nil, Units::WEIGHTS::KG)).to eq('-')
    end
  end

  describe '#distance_in_preferred_unit' do
    it 'converts to the preferred unit' do
      expect(helper.distance_in_preferred_unit(5, Units::DISTANCES::MI)).to eq('8.05 km')
    end
  end

  describe '#speed_in_preferred_unit' do
    it 'converts to the preferred unit per hour' do
      expect(helper.speed_in_preferred_unit(10, Units::DISTANCES::MI)).to eq('16.09 km/h')
    end
  end

  describe '#pace_in_preferred_unit' do
    it 'recomputes the pace for the preferred distance unit' do
      workout = build(:running, duration: 30, distance: 3.1, distance_unit: Units::DISTANCES::MI)
      expect(helper.pace_in_preferred_unit(workout)).to eq(%(6'01"/km))
    end

    it 'is nil without a distance' do
      workout = build(:running, distance: nil)
      expect(helper.pace_in_preferred_unit(workout)).to be_nil
    end
  end

  describe '#height_field_value' do
    it 'shows feet and inches for users in feet' do
      expect(helper.height_field_value(build(:user, height: 5.75, height_unit: Units::HEIGHTS::FT))).to eq(%(5'9"))
    end

    it 'shows the stored number for other units' do
      expect(helper.height_field_value(build(:user, height: 1.75, height_unit: Units::HEIGHTS::M))).to eq('1.75')
    end

    it 'uses the decimal comma in Portuguese and Spanish' do
      user = build(:user, height: 1.75, height_unit: Units::HEIGHTS::M)

      %i[pt-BR es].each { |locale| I18n.with_locale(locale) { expect(helper.height_field_value(user)).to eq('1,75') } }
    end

    it 'shows what was typed when the height is invalid' do
      invalid_user = build(:user, height: 'tall', height_unit: Units::HEIGHTS::FT)
      invalid_user.validate

      expect(helper.height_field_value(invalid_user)).to eq('tall')
    end
  end

  describe '#height_placeholder' do
    it 'shows the feet and inches format for feet' do
      expect(helper.height_placeholder(Units::HEIGHTS::FT)).to eq(%(5'9"))
    end

    it 'shows the unit otherwise' do
      expect(helper.height_placeholder(Units::HEIGHTS::CM)).to eq(Units::HEIGHTS::CM)
    end
  end

  describe '#unit_label_data' do
    it 'keeps a template with a placeholder for the unit' do
      expect(helper.unit_label_data('distance', 'workout.distance'))
        .to include(unit_label_key: 'distance', unit_label_template: 'Distance (__unit__)')
    end
  end

  describe '#unit_suffix_data' do
    it 'shows just the unit by default' do
      expect(helper.unit_suffix_data('weight'))
        .to eq(unit_label_target: 'label', unit_label_key: 'weight', unit_label_template: '__unit__')
    end

    it 'takes a template around the unit' do
      expect(helper.unit_suffix_data('distance', 'min/__unit__')).to include(unit_label_template: 'min/__unit__')
    end
  end

  describe '#unit_options' do
    it 'pairs translated names with unit codes' do
      expect(helper.unit_options(Units::WEIGHTS::ALL)).to eq([['Kilograms (kg)', Units::WEIGHTS::KG], ['Pounds (lbs)', Units::WEIGHTS::LBS]])
    end
  end

  describe '#weight_change_label' do
    it 'signs the change without judging it' do
      expect(helper.weight_change_label(-0.8, 'kg')).to include('−0.8 kg', 'fa-arrow-trend-down')
      expect(helper.weight_change_label(1.25, 'kg')).to include('+1.25 kg', 'fa-arrow-trend-up')
    end

    it 'says when nothing changed or there is nothing to compare' do
      expect(helper.weight_change_label(0.0, 'kg')).to eq(I18n.t('weight.list.no_change'))
      expect(helper.weight_change_label(nil, 'kg')).to include('—')
    end
  end
end
