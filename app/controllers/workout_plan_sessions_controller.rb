# frozen_string_literal: true

class WorkoutPlanSessionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_session

  def show
    return if WorkoutPlanPolicy.new(current_user, @session.workout_plan).view?

    render file: 'public/404.html', status: :unauthorized
  end

  def edit
    return if WorkoutPlanPolicy.new(current_user, @session.workout_plan).manage?

    render file: 'public/404.html', status: :unauthorized
  end

  def update
    unless WorkoutPlanPolicy.new(current_user, @session.workout_plan).manage?
      render file: 'public/404.html', status: :unauthorized
      return
    end

    if @session.update(session_params)
      redirect_to workout_plan_session_path(@session.workout_plan, @session)
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_session
    workout_plan = WorkoutPlan.find(params.expect(:workout_plan_id))
    @session = workout_plan.sessions.find(params.expect(:id))
  end

  def session_params
    params.expect(workout_plan_session: [:session_date, :workout_type, :duration, :distance,
                                         :distance_unit, :weight_unit, :title, :notes, { details: {} }])
  end
end
