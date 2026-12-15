# frozen_string_literal: true

# Rows for the weight history: each weigh-in in the user's preferred unit,
# with the change since the weigh-in before it. `previous` is the entry just
# older than the page, so the last row of a page still gets its change.
class WeightLogPresenter
  Entry = Data.define(:weight, :value, :change)

  def initialize(weights, previous:, unit:)
    @weights = weights.to_a
    @previous = previous
    @unit = unit
  end

  def entries
    values = (weights + [previous].compact).map { |weight| in_unit(weight) }

    weights.each_with_index.map do |weight, index|
      value, older = values.values_at(index, index + 1)
      Entry.new(weight:, value:, change: older && (value - older).round(2))
    end
  end

  private

  attr_reader :weights, :previous, :unit

  def in_unit(weight)
    UnitConverter.convert_weight_between(weight.value, weight.weight_unit, unit)
  end
end
