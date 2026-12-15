# frozen_string_literal: true

class BmiPresenter
  # WHO adult BMI categories, upper bounds exclusive.
  CATEGORY_LIMITS = { underweight: 18.5, healthy: 25, overweight: 30 }.freeze

  def initialize(user)
    @user = user
  end

  def call
    return @call if defined?(@call)

    @call = weight.nil? || height.nil? ? 0 : (weight / (height**2)).round(2)
  end

  def category
    value = call
    return if value.zero?

    CATEGORY_LIMITS.find { |_category, limit| value < limit }&.first || :obesity
  end

  def missing_height?
    height.nil?
  end

  private

  attr_reader :user

  def weight
    last_weight = RecentWeightPresenter.new(user).call
    return if last_weight.nil?

    UnitConverter.convert_weight_between(last_weight.value, last_weight.weight_unit, MeasurementUnits::WEIGHTS::KG)
  end

  def height
    return if user.height.nil?

    UnitConverter.convert_height_between(user.height, user.height_unit, MeasurementUnits::HEIGHTS::M)
  end
end
