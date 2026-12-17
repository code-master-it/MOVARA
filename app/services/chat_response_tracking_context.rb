# frozen_string_literal: true

class ChatResponseTrackingContext
  def initialize(user)
    @user = user
  end

  def call
    nutrition_tracking_lines + weight_history_lines + training_zone_lines
  end

  private

  attr_reader :user

  def nutrition_tracking_lines
    presenter = DietAdherencePresenter.new(user)
    streak = MealDiaryStreakPresenter.new(user)
    adherence = presenter.adherence_percent
    adherence_text = adherence.nil? ? presenter.state.to_s.tr('_', ' ') : "#{adherence}%"

    ["Nutrition adherence (recent 7 days): #{adherence_text}",
     "Meal diary streak: #{streak.streak_weeks} weeks (#{streak.streak_days} consecutive days), " \
     "#{streak.total_weeks} total weeks tracked"]
  end

  def weight_history_lines
    weights = user.weights.order(weight_date: :desc, id: :desc).limit(30)
    return ['Weight history: empty'] unless weights.any?

    ['Weight history (most recent):', *weights.map { |weight| weight_line(weight) }]
  end

  def weight_line(weight)
    "- date=#{weight.weight_date}, value=#{weight.value} #{weight.weight_unit}"
  end

  def training_zone_lines
    zone_text = (1..5).map { |number| training_zone_line(number) }.join(', ')
    ["Heart-rate zones: #{zone_text}"]
  end

  def training_zone_line(number)
    limits = user.training_zones.fetch(number)
    "zone #{number}=#{training_zone_range(limits)}"
  end

  def training_zone_range(limits)
    return "<=#{limits[:max]} bpm" if limits[:min].nil?
    return ">=#{limits[:min]} bpm" if limits[:max].nil?

    "#{limits[:min]}-#{limits[:max]} bpm"
  end
end
