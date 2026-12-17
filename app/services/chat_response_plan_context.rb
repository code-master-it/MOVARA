# frozen_string_literal: true

class ChatResponsePlanContext
  def initialize(user)
    @user = user
  end

  def call
    plan = user.current_workout_plan
    return ['Workout plan: not provided'] unless plan

    [plan_line(plan), *planned_session_lines(plan)].compact
  end

  private

  attr_reader :user

  def plan_line(plan)
    presenter = WorkoutAdherencePresenter.new(user)
    adherence = presenter.adherence_percent
    adherence_text = adherence.nil? ? presenter.state.to_s.tr('_', ' ') : "#{adherence}%"

    "Workout plan: start=#{plan.start_date}, end=#{plan.end_date}, adherence=#{adherence_text}, " \
      "physical_educator=#{plan.physical_educator&.name || 'not provided'}"
  end

  def planned_session_lines(plan)
    plan.sessions.includes(:workout).order(:session_date).map do |session|
      "- planned session: #{planned_session_details(session)}"
    end
  end

  def planned_session_details(session)
    execution = session.workout.present? ? 'completed' : 'not completed'
    "date=#{session.session_date}, type=#{WorkoutType.t(session.workout_type)}, " \
      "status=#{execution}#{duration_field(session)}#{distance_field(session)}#{details_field(session)}"
  end

  def duration_field(session)
    session.duration.present? ? ", duration=#{session.duration} min" : ''
  end

  def distance_field(session)
    session.distance.present? ? ", distance=#{session.distance} #{session.distance_unit}" : ''
  end

  def details_field(session)
    session.details.present? ? ", details=#{session.details}" : ''
  end
end
