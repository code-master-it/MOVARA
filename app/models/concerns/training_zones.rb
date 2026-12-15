# frozen_string_literal: true

module TrainingZones
  extend ActiveSupport::Concern

  included do
    validates :zone_1_max, :zone_2_max, :zone_3_max, :zone_4_max,
              numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 300 }

    validate :training_zone_limits_are_increasing
  end

  def training_zones
    {
      1 => { min: nil, max: zone_1_max },
      2 => { min: zone_1_max + 1, max: zone_2_max },
      3 => { min: zone_2_max + 1, max: zone_3_max },
      4 => { min: zone_3_max + 1, max: zone_4_max },
      5 => { min: zone_4_max + 1, max: nil }
    }
  end

  def training_zone_for(bpm)
    training_zones.find do |_number, limits|
      (limits[:min].nil? || bpm >= limits[:min]) &&
        (limits[:max].nil? || bpm <= limits[:max])
    end&.first
  end

  private

  def training_zone_limits_are_increasing
    limits = [zone_1_max, zone_2_max, zone_3_max, zone_4_max]
    return if limits.any?(&:nil?) || limits.each_cons(2).all? { |low, high| low < high }

    errors.add(:zone_1_max, :not_increasing)
  end
end
