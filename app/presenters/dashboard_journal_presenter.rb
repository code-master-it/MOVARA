# frozen_string_literal: true

# What the user logged day by day: today's checklist, a week by habit
# and training minutes per day.
class DashboardJournalPresenter
  attr_reader :today

  def initialize(user, today: Date.current)
    @user = user
    @today = today
  end

  def today_weight
    weights_in(today..today).last
  end

  def today_meal_diary
    meal_diaries_in(today..today).first
  end

  def today_workouts
    workouts_in(today..today)
  end

  def logged_today_count
    [today_weight, today_meal_diary, today_workouts.first].count(&:present?)
  end

  # One day of the week grid: the meal diary, the workouts and the last weigh-in logged that day.
  WeekDay = Data.define(:date, :meal_diary, :workouts, :weight, :today) do
    def future? = date > today

    def today? = date == today

    def logged?(habit)
      { meal: meal_diary.present?, workout: workouts.any?, weight: weight.present? }.fetch(habit)
    end
  end

  HABITS = %i[meal workout weight].freeze

  # Monday to Sunday of the week starting on start (this week by default), with what was logged each day.
  def week(start = today.beginning_of_week)
    days = start.all_week
    diaries = meal_diaries_in(days).index_by(&:diary_date)
    trainings = workouts_in(days).group_by(&:workout_date)
    weighings = weights_in(days).index_by(&:weight_date)

    days.map do |date|
      WeekDay.new(date:, meal_diary: diaries[date], workouts: trainings.fetch(date, []),
                  weight: weighings[date], today:)
    end
  end

  # How many day-and-habit cells of a week were logged, out of 21.
  def logged_count(week)
    week.sum { |day| HABITS.count { |habit| day.logged?(habit) } }
  end

  def training_minutes_by_date(period_in_days, sport = nil)
    scope = user.workouts.where(workout_date: (today - period_in_days)..today)
    scope = scope.public_send(sport) if sport
    scope.group(:workout_date).sum(:duration).transform_values(&:round)
  end

  def meal_calories(meal_diary)
    meal_diary.total_calories
  end

  private

  attr_reader :user

  def weights_in(days)
    user.weights.where(weight_date: days).order(:weight_date, :created_at).to_a
  end

  def meal_diaries_in(days)
    user.meal_diaries.where(diary_date: days).includes(meals: :meal_foods).order(:diary_date).to_a
  end

  def workouts_in(days)
    user.workouts.where(workout_date: days).order(:workout_date, :created_at).to_a
  end
end
