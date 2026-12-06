# frozen_string_literal: true

class ChatResponseContext
  WORKOUT_ASSOCIATIONS = {
    running: :runnings,
    walking: :walkings,
    cycling: :cyclings,
    swimming: :swimmings,
    weightlifting: :weightliftings,
    yoga: :yogas,
    soccer: :soccers,
    basketball: :basketballs,
    tennis: :tennis,
    martial_arts: :martial_arts,
    other: :others
  }.freeze

  def initialize(user)
    @user = user
  end

  def call
    (identity_and_diet_lines + progress_and_workout_lines).join("\n")
  end

  def identity_and_diet_lines
    ChatResponseIdentityContext.new(user).call + account_and_goal_lines + diet_and_meal_lines
  end

  def progress_and_workout_lines
    ChatResponseTrackingContext.new(user).call + workout_history_lines +
      ChatResponsePlanContext.new(user).call
  end

  private

  attr_reader :user

  def account_and_goal_lines
    ["Account type: #{user.account_type}", 'Data scope: coaching data for this person']
  end

  def diet_and_meal_lines
    latest_diet = user.diets.order(end_date: :desc, id: :desc).first
    meals = latest_diet ? latest_diet.meals.order(:schedule).limit(20) : []
    diet_lines(latest_diet) + meal_lines(meals)
  end

  def diet_lines(diet)
    return ['Current diet: not provided'] unless diet

    height = user.height ? "#{user.height} #{user.height_unit}" : 'not provided'
    ["Current diet: start=#{diet.start_date}, end=#{diet.end_date}, " \
     "initial_weight=#{diet.initial_weight} #{diet.weight_unit}, " \
     "target_weight=#{diet.target_weight} #{diet.weight_unit}, height=#{height}"]
  end

  def meal_lines(meals)
    return ['Meals: not provided'] unless meals.any?

    ['Meals in current diet:', *meals.map { |meal| meal_line(meal) }]
  end

  def meal_line(meal)
    "- schedule=#{meal.schedule}, type=#{meal.meal_type}, description=#{meal.description}"
  end

  def workout_history_lines
    workout_types.flat_map do |type, association|
      records = user.public_send(association).order(workout_date: :desc, id: :desc).limit(10)
      workout_type_lines(type, records)
    end
  end

  def workout_types
    WorkoutType::MAPPING.keys.index_with { |type| type_association(type) }
  end

  def type_association(type)
    WORKOUT_ASSOCIATIONS.fetch(type)
  end

  def workout_type_lines(type, records)
    name = WorkoutType.t(type)
    return ["#{name} history: empty"] unless records.any?

    ["#{name} history (most recent):", *records.map { |workout| workout_line(workout) }]
  end

  def workout_line(workout)
    heart_rate = heart_rate_field(workout)
    "- date=#{workout.workout_date}, #{distance_field(workout)}duration=#{workout.duration}, " \
      "calories=#{workout.calories}, details=#{workout.details}#{heart_rate}#{weight_unit_field(workout)}"
  end

  def distance_field(workout)
    return '' if workout.distance.blank?

    "distance=#{workout.distance} #{workout.distance_unit}, "
  end

  def weight_unit_field(workout)
    workout.weightlifting? ? ", weight_unit=#{workout.weight_unit}" : ''
  end

  def heart_rate_field(workout)
    return '' if workout.average_heart_rate.blank?

    zone = user.training_zone_for(workout.average_heart_rate)
    ", average_heart_rate=#{workout.average_heart_rate} bpm, zone=#{zone}"
  end
end
