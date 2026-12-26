# frozen_string_literal: true

class Cycling < Workout
  attribute :details, Details::Cycling.to_type

  validates :distance, presence: true, numericality: { greater_than: 0 }

  before_save :calculate_average_speed

  private

  def calculate_average_speed
    details.avg_speed = (distance / (duration / 60)).round(1)
  end
end
