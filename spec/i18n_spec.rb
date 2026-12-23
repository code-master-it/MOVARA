# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Translations' do
  def flatten_translations(tree, prefix = nil)
    tree.flat_map do |key, value|
      path = [prefix, key].compact.join('.')
      value.is_a?(Hash) ? flatten_translations(value, path).to_a : [[path, value]]
    end.to_h
  end

  def interpolations(text)
    text.to_s.scan(/%\{\w+\}/).sort
  end

  let(:english) do
    Rails.root.glob('config/locales/*en.yml').map { |file| flatten_translations(YAML.load_file(file)['en']) }
         .reduce(:merge)
  end

  %i[pt-BR es].each do |locale|
    it "covers every English text in #{locale}" do
      missing = english.keys.reject { |key| I18n.exists?(key, locale) }

      expect(missing).to be_empty
    end

    it "keeps the interpolations of the app texts in #{locale}" do
      translated = flatten_translations(YAML.load_file(Rails.root.join("config/locales/#{locale}.yml"))[locale.to_s])
      broken = translated.select do |key, text|
        english.key?(key) && interpolations(text) != interpolations(english[key])
      end

      expect(broken).to be_empty
    end

    it "names every attribute shown in validation messages in #{locale}" do
      attributes = {
        User => %i[name email password height locale professional_type zone_1_max zone_2_max zone_3_max zone_4_max],
        Weight => %i[weight_date value weight_unit],
        Diet => %i[initial_weight target_weight start_date end_date meals],
        Meal => %i[schedule description meal_type diet meal_foods],
        MealFood => %i[food_name metric_serving_amount],
        MealDiary => %i[diary_date meals],
        Workout => %i[workout_type workout_date duration distance average_heart_rate workout_plan_session details],
        WorkoutPlan => %i[start_date end_date sessions],
        WorkoutPlanSession => %i[session_date workout_type duration distance],
        ProfessionalAssignment => %i[client nutritionist physical_educator]
      }
      missing = attributes.flat_map do |model, names|
        names.map { |name| "activerecord.attributes.#{model.model_name.i18n_key}.#{name}" }
      end
      missing.reject! { |key| I18n.exists?(key, locale) }

      expect(missing).to be_empty
    end
  end
end
