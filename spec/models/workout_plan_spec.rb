# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkoutPlan, type: :model do
  it 'requires an end date on or after the start date' do
    educator = create(:user, account_type: :professional, professional_type: :physical_educator,
                             country_code: 'BR', professional_credential: 'CREF',
                             professional_registration_number: '456')
    plan = described_class.new(user: create(:user), physical_educator: educator,
                               start_date: Date.current, end_date: Date.current - 1.day)

    expect(plan).not_to be_valid
  end

  it 'returns the latest plan as the current plan for a user' do
    user = create(:user)
    educator = create(:user, account_type: :professional, professional_type: :physical_educator,
                             country_code: 'BR', professional_credential: 'CREF',
                             professional_registration_number: '456')
    create(:workout_plan, user:, physical_educator: educator,
                          start_date: 2.weeks.ago.to_date, end_date: 1.week.ago.to_date)
    latest = create(:workout_plan, user:, physical_educator: educator,
                                   start_date: Date.current, end_date: 4.weeks.from_now.to_date)

    expect(user.current_workout_plan).to eq(latest)
  end

  describe '.active_on' do
    let(:date) { Date.new(2026, 6, 15) }

    it 'includes plans whose period contains the date' do
      plan = create(:workout_plan, start_date: date - 1.day, end_date: date + 1.day)

      expect(described_class.active_on(date)).to include(plan)
    end

    it 'includes plans starting on the date' do
      plan = create(:workout_plan, start_date: date, end_date: date + 1.day)

      expect(described_class.active_on(date)).to include(plan)
    end

    it 'includes plans ending on the date' do
      plan = create(:workout_plan, start_date: date - 1.day, end_date: date)

      expect(described_class.active_on(date)).to include(plan)
    end

    it 'excludes plans that ended before the date' do
      plan = create(:workout_plan, start_date: date - 2.days, end_date: date - 1.day)

      expect(described_class.active_on(date)).not_to include(plan)
    end

    it 'excludes plans that start after the date' do
      plan = create(:workout_plan, start_date: date + 1.day, end_date: date + 2.days)

      expect(described_class.active_on(date)).not_to include(plan)
    end
  end

  describe '.active' do
    it 'returns only plans active today' do
      active = create(:workout_plan, start_date: Date.current - 1.day, end_date: Date.current + 1.day)
      create(:workout_plan, start_date: Date.current - 2.days, end_date: Date.current - 1.day)
      create(:workout_plan, start_date: Date.current + 1.day, end_date: Date.current + 2.days)

      expect(described_class.active).to contain_exactly(active)
    end
  end

  it 'destroys sessions when the plan is destroyed' do
    plan = create(:workout_plan)
    create(:workout_plan_session, workout_plan: plan, session_date: plan.start_date)

    expect { plan.destroy }.to change(WorkoutPlanSession, :count).by(-1)
  end

  it 'accepts nested sessions' do
    educator = create(:user, account_type: :professional, professional_type: :physical_educator,
                             country_code: 'BR', professional_credential: 'CREF',
                             professional_registration_number: '456')
    plan = described_class.new(
      user: create(:user), physical_educator: educator,
      start_date: Date.current, end_date: 1.week.from_now.to_date,
      sessions_attributes: [{ session_date: Date.current, workout_type: :running, duration: 45 }]
    )

    expect(plan).to be_valid
    expect(plan.sessions.first.workout_type).to eq('running')
  end

  it 'rejects nested sessions without a session date' do
    educator = create(:user, account_type: :professional, professional_type: :physical_educator,
                             country_code: 'BR', professional_credential: 'CREF',
                             professional_registration_number: '456')
    plan = described_class.new(
      user: create(:user), physical_educator: educator,
      start_date: Date.current, end_date: 1.week.from_now.to_date,
      sessions_attributes: [{ session_date: nil, workout_type: :running, duration: 45 }]
    )

    expect(plan).to be_valid
    expect(plan.sessions).to be_empty
  end
end
