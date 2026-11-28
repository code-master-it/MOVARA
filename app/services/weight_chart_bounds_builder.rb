# frozen_string_literal: true

class WeightChartBoundsBuilder
  def self.call(weights)
    values = weights.values.map(&:to_f)
    return {} if values.empty?

    step = 2

    {
      min: (values.min / step).floor * step,
      max: (values.max / step).ceil * step
    }
  end
end
