# frozen_string_literal: true

# The "highlight" column of the workouts list: the one or two numbers that
# matter most for each sport, in the user's preferred units. Also the sport
# detail fields of the workout form.
module WorkoutsHelper
  # Each sport's optional fields, by kind: count (whole number), text, choice
  # (one of a model's styles), pace and speed (read-only, worked out from
  # distance and duration) and weight (a number with its unit).
  DETAIL_FIELDS = {
    running: [{ attribute: :avg_pace, kind: :pace }],
    walking: [{ attribute: :steps, kind: :count }],
    cycling: [{ attribute: :avg_speed, kind: :speed }],
    swimming: [{ attribute: :style, kind: :choice, options: Details::Swimming::VALID_STYLES },
               { attribute: :laps, kind: :count }],
    weightlifting: [{ attribute: :exercises_count, kind: :count }, { attribute: :volume, kind: :weight }],
    yoga: [{ attribute: :style, kind: :choice, options: Details::Yoga::VALID_STYLES }],
    soccer: [{ attribute: :goals, kind: :count }, { attribute: :position, kind: :text }],
    basketball: [{ attribute: :points, kind: :count }, { attribute: :rebounds, kind: :count }],
    tennis: [{ attribute: :sets_won, kind: :count }, { attribute: :sets_lost, kind: :count }],
    martial_arts: [{ attribute: :style, kind: :choice, options: Details::MartialArts::VALID_STYLES },
                   { attribute: :belt, kind: :text }]
  }.freeze

  HIGHLIGHT_HEADERS = {
    soccer: 'workout.details.goals',
    basketball: 'workout.details.points',
    weightlifting: 'workout.details.exercises_count',
    tennis: 'workout.details.sets_won'
  }.freeze

  def workout_highlight_header(type)
    return t('workout.highlights') if type.blank?

    sport = type.to_sym
    return t('workout.distance_label') if WorkoutType::DISTANCE_SPORTS.include?(sport)

    t(HIGHLIGHT_HEADERS.fetch(sport, 'workout.details.style'))
  end

  # Sport detail inputs post as workout[details][attribute]. Ids carry the sport
  # because several sports share an attribute (style).
  def workout_detail_field(workout, sport, attribute)
    { id: "workout_#{sport}_#{attribute}", name: "workout[details][#{attribute}]",
      value: workout_detail_value(workout, attribute) }
  end

  def workout_detail_value(workout, attribute)
    details = workout.details
    details.public_send(attribute) if details.respond_to?(attribute)
  end

  # The workout-form Stimulus target that shows a sport's fields: martialArtsFields.
  def workout_detail_target(sport)
    "#{sport.to_s.camelize(:lower)}Fields"
  end

  def workout_style_options(styles)
    styles.map { |style| [workout_style_name(style), style] }
  end

  # Returns [main, secondary]; either can be nil.
  def workout_highlight(workout)
    builder = "#{workout.workout_type}_highlight"
    respond_to?(builder, true) ? send(builder, workout) : [nil, nil]
  end

  private

  def workout_style_name(style)
    style && t("workout.styles.#{style}", default: style.titleize)
  end

  def running_highlight(workout)
    [workout_distance(workout), pace_in_preferred_unit(workout)]
  end

  def walking_highlight(workout)
    [workout_distance(workout), workout_count(:steps, workout_detail(workout, :steps))]
  end

  def cycling_highlight(workout)
    speed = workout_detail(workout, :avg_speed)
    [workout_distance(workout), speed && speed_in_preferred_unit(speed, workout.distance_unit)]
  end

  def swimming_highlight(workout)
    [workout_distance(workout), workout_count(:laps, workout_detail(workout, :laps))]
  end

  def weightlifting_highlight(workout)
    volume = workout_detail(workout, :volume)
    [workout_count(:exercises, workout_detail(workout, :exercises_count)),
     volume && weight_in_preferred_unit(volume, workout.weight_unit)]
  end

  def yoga_highlight(workout)
    [workout_style_name(workout_detail(workout, :style)), nil]
  end

  def soccer_highlight(workout)
    [workout_count(:goals, workout_detail(workout, :goals)), workout_detail(workout, :position)]
  end

  def basketball_highlight(workout)
    [workout_count(:points, workout_detail(workout, :points)),
     workout_count(:rebounds, workout_detail(workout, :rebounds))]
  end

  def tennis_highlight(workout)
    won = workout_detail(workout, :sets_won)
    lost = workout_detail(workout, :sets_lost)
    return [nil, nil] if won.nil? && lost.nil?

    [t('workout.counts.sets_score', won: won || 0, lost: lost || 0), nil]
  end

  def martial_arts_highlight(workout)
    [workout_style_name(workout_detail(workout, :style)), workout_detail(workout, :belt)]
  end

  def workout_distance(workout)
    workout.distance && distance_in_preferred_unit(workout.distance, workout.distance_unit)
  end

  def workout_detail(workout, attribute)
    workout_detail_value(workout, attribute).presence
  end

  def workout_count(key, value)
    return if value.nil?

    t("workout.counts.#{key}", count: value.to_i, formatted: number_with_delimiter(value.to_i))
  end
end
