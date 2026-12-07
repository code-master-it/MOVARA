# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DashboardJournalPresenter do
  subject(:journal) { described_class.new(user, today: today) }

  let(:user) { create(:user) }
  let(:today) { Date.new(2026, 12, 2) } # a Wednesday

  describe 'today' do
    it 'is empty when nothing was logged today' do
      create(:weight, user: user, weight_date: today - 1)

      expect(journal.today_weight).to be_nil
      expect(journal.today_meal_diary).to be_nil
      expect(journal.today_workouts).to be_empty
      expect(journal.logged_today_count).to eq(0)
    end

    it 'returns what was logged today and counts each habit once' do
      weight = create(:weight, user: user, weight_date: today)
      diary = create(:meal_diary, user: user, diary_date: today)
      create(:running, user: user, workout_date: today, duration: 30)
      create(:cycling, user: user, workout_date: today, duration: 20)

      expect(journal.today_weight).to eq(weight)
      expect(journal.today_meal_diary).to eq(diary)
      expect(journal.today_workouts.size).to eq(2)
      expect(journal.logged_today_count).to eq(3)
    end
  end

  describe '#week' do
    it 'marks what was logged on each day from Monday to Sunday' do
      create(:meal_diary, user: user, diary_date: today - 2)
      create(:running, user: user, workout_date: today - 1, duration: 30)
      create(:weight, user: user, weight_date: today)
      create(:weight, user: user, weight_date: today - 7)

      week = journal.week
      logged = ->(day) { described_class::HABITS.select { |habit| day.logged?(habit) } }

      expect(week.map(&:date)).to eq((Date.new(2026, 11, 30)..Date.new(2026, 12, 6)).to_a)
      expect(week.first(3).map(&logged)).to eq([[:meal], [:workout], [:weight]])
      expect(week.map(&:future?)).to eq([false, false, false, true, true, true, true])
      expect(week[2]).to be_today
    end

    it 'shows an earlier week from its Monday' do
      workout = create(:running, user: user, workout_date: today - 9, duration: 30)

      week = journal.week(Date.new(2026, 11, 23))

      expect(week.map(&:date)).to eq((Date.new(2026, 11, 23)..Date.new(2026, 11, 29)).to_a)
      expect(week[0].workouts).to eq([workout])
      expect(week.none?(&:future?)).to be(true)
    end
  end

  describe '#logged_count' do
    it 'counts the logged day-and-habit cells of a week' do
      create(:meal_diary, user: user, diary_date: today - 2)
      create(:running, user: user, workout_date: today - 2, duration: 30)
      create(:weight, user: user, weight_date: today)

      expect(journal.logged_count(journal.week)).to eq(3)
    end
  end

  describe '#training_minutes_by_date' do
    before do
      create(:running, user: user, workout_date: today, duration: 30.4)
      create(:cycling, user: user, workout_date: today, duration: 20)
      create(:running, user: user, workout_date: today - 3, duration: 45)
      create(:running, user: user, workout_date: today - 40, duration: 60)
    end

    it 'sums every sport per day within the period' do
      expect(journal.training_minutes_by_date(30)).to eq(today => 50, (today - 3) => 45)
    end

    it 'keeps only the given sport' do
      expect(journal.training_minutes_by_date(30, :running)).to eq(today => 30, (today - 3) => 45)
    end
  end

  describe '#meal_calories' do
    it 'adds the calories of every food in the diary' do
      diary = create(:meal_diary, user: user, diary_date: today)
      meal = create(:meal, meal_diary: diary, diet: nil)
      create(:meal_food, meal: meal, calories: 300.4)
      create(:meal_food, meal: meal, calories: 110.2)

      expect(journal.meal_calories(diary.reload)).to eq(411)
    end

    it 'falls back to the meal total for meals without foods, ignoring blanks' do
      diary = create(:meal_diary, user: user, diary_date: today)
      create(:meal, meal_diary: diary, diet: nil, calories: 410.6)
      create(:meal, meal_diary: diary, diet: nil, calories: nil)

      expect(journal.meal_calories(diary.reload)).to eq(411)
    end
  end
end
