# frozen_string_literal: true

class StreakNotificationService
  INACTIVITY_DAYS = 7

  def initialize(user, now: Time.current)
    @user = user
    @today = now.to_date
  end

  def call
    return [] if user.account_type_professional?

    add_weight_inactivity
    add_workout_inactivity
    add_meal_streak_started
    add_meal_streak_broken
    unread_notifications
  end

  def notifications
    return [] if user.account_type_professional?

    unread_notifications
  end

  private

  attr_reader :user, :today

  def unread_notifications
    user.notifications.unread.recent.limit(20)
  end

  def add_weight_inactivity
    last_date = user.weights.maximum(:weight_date)
    return unless inactivity_reached?(last_date)

    create_notification(
      category: :weight,
      action_type: 'weight_inactive',
      action_key: inactivity_key(last_date),
      title: I18n.t('notifications.weight_inactive.title'),
      body: I18n.t('notifications.weight_inactive.body', days: inactive_days(last_date))
    )
  end

  def add_workout_inactivity
    last_date = user.workouts.maximum(:workout_date)
    return unless inactivity_reached?(last_date)

    create_notification(
      category: :workout,
      action_type: 'workout_inactive',
      action_key: inactivity_key(last_date),
      title: I18n.t('notifications.workout_inactive.title'),
      body: I18n.t('notifications.workout_inactive.body', days: inactive_days(last_date))
    )
  end

  def add_meal_streak_started
    streak = StreakPresenter.new(user.meal_diaries, :diary_date)
    weeks = streak.streak_weeks
    return if weeks < 2

    create_notification(
      category: :streak,
      action_type: 'meal_streak_started',
      action_key: "#{weeks}-#{active_or_previous_week}",
      title: I18n.t('notifications.streak_started.title'),
      body: I18n.t('notifications.streak_started.body', weeks: weeks)
    )
  end

  def add_meal_streak_broken
    latest = user.meal_diaries.maximum(:diary_date)
    return if latest.nil? || streak_still_recent?(latest)

    previous = user.meal_diaries.where(diary_date: ...latest)
    return if StreakPresenter.new(previous, :diary_date).streak_weeks.zero?

    create_broken_streak_notification(latest)
  end

  def streak_still_recent?(latest)
    today.beginning_of_week(:monday) < latest.beginning_of_week(:monday) + 1.week
  end

  def create_broken_streak_notification(latest)
    create_notification(
      category: :streak,
      action_type: 'meal_streak_broken',
      action_key: "#{latest}-#{today.beginning_of_week(:monday)}",
      title: I18n.t('notifications.streak_broken.title'),
      body: I18n.t('notifications.streak_broken.body')
    )
  end

  def inactivity_reached?(last_date)
    return false unless last_date

    inactive_days(last_date) >= INACTIVITY_DAYS
  end

  def inactive_days(last_date)
    (today - last_date).to_i
  end

  def inactivity_key(last_date)
    "#{today.beginning_of_week(:monday)}-#{last_date}"
  end

  def active_or_previous_week
    this_week = today.beginning_of_week(:monday)
    dates = user.meal_diaries.distinct.pluck(:diary_date)
    dates.any? { |date| date.beginning_of_week(:monday) == this_week } ? this_week : this_week - 1.week
  end

  def create_notification(attributes)
    user.notifications.find_or_create_by!(
      action_type: attributes.fetch(:action_type),
      action_key: attributes.fetch(:action_key)
    ) do |notification|
      notification.category = attributes.fetch(:category)
      notification.title = attributes.fetch(:title)
      notification.body = attributes.fetch(:body)
    end
  end
end
