# frozen_string_literal: true

class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    filters = ::DashboardFilters.new(params)
    @period_in_days = filters.period_in_days
    @active_tab = filters.active_tab
    @week_start = filters.week_start
    @professional_dashboard = professional_dashboard?

    if @professional_dashboard
      assign_professional_dashboard_data
    else
      assign_dashboard_data
    end
  end

  def assign_dashboard_data
    assign_presenter_data
    assign_week_data
    assign_weight_data
    assign_workout_data
  end

  def assign_presenter_data
    @weight_goal = ::WeightGoalPresenter.new(current_user)
    @bmi = ::BmiPresenter.new(current_user)
    assign_recent_weight_data

    @nutrition_adherence = ::DietAdherencePresenter.new(current_user)
    @meal_diary_streak = ::MealDiaryStreakPresenter.new(current_user)
    @workout_adherence = ::WorkoutAdherencePresenter.new(current_user)
    @journal = ::DashboardJournalPresenter.new(current_user)
  end

  def assign_week_data
    @week = @journal.week(@week_start)
    @current_week = @week_start == @journal.today.beginning_of_week
  end

  def assign_recent_weight_data
    presenter = ::RecentWeightPresenter.new(current_user)
    @recent_weight = presenter.call
    @weight_trend_30_days = presenter.trend_30_days
  end

  def assign_weight_data
    @weights = ::WeightQuery.weights_for_chart(current_user, @period_in_days)
    @weight_chart_bounds = ::WeightChartBoundsBuilder.call(@weights)
  end

  def assign_workout_data
    assign_workout_charts
    assign_monthly_training_minutes
    assign_workout_plans
  end

  def assign_workout_charts
    workout_charts = ::WorkoutQuery.chart_data(current_user, @period_in_days)
    @visible_sports = ::ActivityTabsPresenter.new(workout_charts, @active_tab).visible
  end

  def assign_monthly_training_minutes
    @monthly_training_minutes = current_user.workouts
                                            .where(workout_date: Date.current.all_month)
                                            .sum(:duration)
                                            .round
  end

  def assign_workout_plans
    @workout_plans = visible_workout_plans
    @workout_plan_count = @workout_plans.active.count
    @current_workout_plan = current_workout_plan
    @workout_plan_sessions = workout_plan_sessions
  end

  def current_workout_plan
    @workout_plans.active.order(start_date: :desc).first
  end

  def workout_plan_sessions
    return WorkoutPlanSession.none unless @current_workout_plan

    @current_workout_plan.sessions
                         .includes(:workout)
                         .where(session_date: Date.current..@current_workout_plan.end_date)
                         .order(:session_date)
                         .limit(7)
  end

  def visible_workout_plans
    if current_user.account_type_admin?
      WorkoutPlan.all
    elsif current_user.valid_physical_educator?
      WorkoutPlan.where(physical_educator: current_user)
    else
      current_user.workout_plans
    end.order(end_date: :desc, start_date: :desc)
  end

  def assign_professional_dashboard_data
    data = ::ProfessionalDashboardDataService.new(current_user).call
    @professional_clients = data[:clients]
    @professional_client_count = data[:client_count]
    @professional_active_plans_count = data[:active_plans_count]
    @professional_client_summaries = data[:client_summaries]

    @professional_pending_invitations = if current_user.valid_nutritionist?
                                          current_user.nutritionist_invitations.pending
                                                       .includes(:client)
                                                       .order(created_at: :desc)
                                        elsif current_user.valid_physical_educator?
                                          current_user.physical_educator_invitations.pending
                                                       .includes(:client)
                                                       .order(created_at: :desc)
                                        else
                                          ProfessionalInvitation.none
                                        end
  end

  private

  helper_method :dashboard_link_params

  # Dashboard links keep the chart period, the sport and the week, changing only what they set.
  def dashboard_link_params(**overrides)
    { period_in_days: @period_in_days, active_tab: @active_tab, week: (@week_start.iso8601 unless @current_week) }
      .merge(overrides).compact
  end

  def professional_dashboard?
    current_user.valid_nutritionist? || current_user.valid_physical_educator?
  end
end
