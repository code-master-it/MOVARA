# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/dashboard', type: :request do
  def page
    response.parsed_body
  end

  describe 'when user is not signed in' do
    describe 'GET /index' do
      it 'redirects to the index' do
        get root_path
        expect(response).to have_http_status(302)
      end
    end
  end

  describe 'when user is signed in' do
    let!(:user) { create(:user) }

    before do
      sign_in user
      create(:weight, user: user, value: 70.5, weight_date: 2.days.ago)
      create(:weight, user: user, value: 72.3, weight_date: 1.day.ago)
    end

    describe 'GET /index' do
      it 'renders a successful response' do
        get root_path
        expect(response).to be_successful
      end

      it 'uses default period when period is not provided' do
        expect(WeightQuery).to receive(:weights).with(user, 30).and_call_original
        expect(WorkoutQuery).to receive(:chart_data).with(user, 30).and_call_original

        get root_path
      end

      it 'uses period from params when provided' do
        expect(WeightQuery).to receive(:weights).with(user, 60).and_call_original
        expect(WorkoutQuery).to receive(:chart_data).with(user, 60).and_call_original

        get root_path, params: { period_in_days: 60, active_tab: 'running' }
      end

      it 'renders every period link inside the dashboard frame, keeping the activity' do
        get root_path, params: { period_in_days: 90, active_tab: 'cycling' }

        periods = page.css('.period-btn')
        expect(periods.pluck('href')).to eq(
          [30, 60, 90].map { |days| root_path(period_in_days: days, active_tab: 'cycling') }
        )
        expect(periods.pluck('data-turbo-frame').uniq).to eq(['main'])
        expect(page.at_css('.period-btn[aria-current="true"]').text).to include('90')
      end

      it 'falls back to the default period and activity for unknown values' do
        expect(WeightQuery).to receive(:weights).with(user, 30).and_call_original

        get root_path, params: { period_in_days: 'abc', active_tab: 'unknown' }

        expect(response).to be_successful
        expect(page.at_css('.period-btn[aria-current="true"]').text).to include('30')
        expect(page.at_css('.fit-chip[aria-current="true"]').text.strip).to eq(I18n.t('dashboard.story.all'))
      end

      it "shows today's checklist and the week by habit" do
        create(:running, user: user, workout_date: Date.current, duration: 30)

        get root_path

        expect(page.css('.fit-today-item').size).to eq(3)
        expect(page.css('.fit-today-item.is-done').size).to eq(1)
        expect(page.at_css('.fit-today-head').text).to include(I18n.t('dashboard.week.today_count', count: 1))
        expect(page.css('.fit-week-grid tbody tr').size).to eq(3)
        expect(page.css('.fit-week-grid thead th.is-today').size).to eq(1)
      end

      it 'shows an earlier week and keeps it in the other links' do
        monday = Date.current.beginning_of_week - 7
        create(:running, user: user, workout_date: monday, duration: 30)

        get root_path, params: { week: monday.iso8601, active_tab: 'running' }

        expect(page.at_css('#week-title').text).to include(I18n.l(monday, format: :month_day))
        logged = DashboardJournalPresenter.new(user).then { |journal| journal.logged_count(journal.week(monday)) }
        expect(page.at_css('.fit-week-head').text).to include(I18n.t('dashboard.week.logged_count', count: logged))
        this_week_path = root_path(active_tab: 'running', period_in_days: 30)
        expect(page.css('.fit-week-nav a').pluck('href')).to include(this_week_path)
        expect(page.at_css('.fit-chip')['href']).to include("week=#{monday.iso8601}")
      end

      it 'offers to log each habit for any day up to today' do
        get root_path

        today = Date.current.iso8601
        panel = page.at_css("#week-day-#{today}")
        expect(panel.css('a').pluck('href'))
          .to eq([new_meal_diary_path(date: today), new_weight_path(date: today), new_workout_path(date: today)])
        expect(page.css('.fit-week-panel').size).to eq(Date.current.cwday)
      end

      it 'logs a workout of the sport the chart shows' do
        get root_path, params: { active_tab: 'running' }

        button = page.at_css('.fit-progress-log')
        expect(button['href']).to eq(new_workout_path(workout_type: :running))
        expect(button.text.strip).to eq(I18n.t('dashboard.story.log_sport', sport: 'running'))
      end

      it 'shows the section navigation with the current section marked' do
        get root_path

        expect(response.body).not_to include('fit-sidebar')
        expect(response.body).to include('class="fit-tabbar"')
        expect(response.body).to include(meal_diaries_path, workout_plans_path, diets_path)
        expect(response.body).to match(/aria-current="page"[^>]*>\s*<i class="fa fa-house"/)
      end

      it 'shows the account menu with the plan, the theme choice and a direct sign out' do
        user.update!(account_type: :premium)

        get root_path

        menu = page.at_css('#user-menu-dropdown')
        expect(menu.at_css('.fit-user-menu__plan')['href']).to eq(plans_path)
        expect(menu.at_css('.fit-user-menu__plan').text).to include(I18n.t('user.plan', tier: 'Premium'))
        expect(menu.css('input[name="theme"]').pluck('value')).to eq(%w[light dark system])
        expect(menu.at_css('.fit-user-menu__signout')['data-turbo-confirm']).to be_nil
        expect(menu.css('.fit-user-menu__item').pluck('href')).to include(training_zones_path)
      end

      it 'links training zones from the training card and the More menu' do
        get root_path

        expect(page.css('.fit-summary-row').pluck('href')).to include(training_zones_path)
        expect(page.css('.fit-tabbar-menu-link').pluck('href')).to include(training_zones_path)
      end

      it 'sets the page title and the quick log actions' do
        get root_path

        expect(response.body).to include("<title>#{I18n.t('dashboard.page_title')} · MOVARA</title>")
        expect(response.body).to include(new_meal_diary_path)
        expect(response.body).to include(I18n.t('dashboard.quick_log.meal'))
      end

      it 'offers an activity filter only for sports with records in the period' do
        create(:running, user: user, workout_date: Date.current, duration: 30)

        get root_path

        expect(page.css('.fit-chip').map { |chip| chip.text.strip }).to eq(
          [I18n.t('dashboard.story.all'), I18n.t('workout.types.running')]
        )
      end

      it 'keeps the active sport as a filter even without records' do
        get root_path, params: { active_tab: 'tennis' }

        expect(page.at_css('.fit-chip[aria-current="true"]').text.strip).to eq(I18n.t('workout.types.tennis'))
      end

      it 'shows the BMI on the WHO band scale' do
        user.update!(height: 1.80)

        get root_path

        expect(response.body).to include('class="fit-bmi-scale"')
        expect(response.body).to include(I18n.t('dashboard.bmi_categories.healthy'))
      end

      it 'marks the current weight on the journey to the target' do
        create(:diet, user: user, initial_weight: 80, target_weight: 70, weight_unit: Units::WEIGHTS::KG)

        get root_path

        expect(response.body).to include('class="fit-journey"')
        expect(response.body).to include(I18n.t('dashboard.to_go', weight: '2.3 kg'))
      end

      it 'asks for the height when BMI cannot be calculated' do
        user.update!(height: nil)

        get root_path

        expect(response.body).to include(I18n.t('dashboard.bmi_add_height'))
      end

      it 'keeps the requested activity across periods' do
        get root_path, params: { period_in_days: 60, active_tab: 'soccer' }

        expect(response).to be_successful
        expect(page.at_css('.fit-chip[aria-current="true"]').text.strip).to eq(I18n.t('workout.types.soccer'))
      end

      it 'shows meal diary streak and total weeks with records' do
        create(:meal_diary, user: user, diary_date: Date.current)
        create(:meal_diary, user: user, diary_date: 1.week.ago.to_date)

        get root_path

        expect(response).to be_successful
        expect(response.body).to include(I18n.t('dashboard.streak_weeks', count: 2))
        expect(response.body).to include(I18n.t('dashboard.total_weeks', count: 2))
      end

      it 'shows total workout duration for the current month' do
        create(:running, user: user, workout_date: Time.current.to_date, duration: 75)
        create(:cycling, user: user, workout_date: Time.current.to_date, duration: 20)
        create(:running, user: user, workout_date: 1.month.ago.to_date, duration: 60)

        get root_path

        expect(response).to be_successful
        expect(response.body).to include(I18n.t('workout.training'))
        expect(response.body).to include(I18n.t('workout.training_duration', hours: 1, minutes: 35))
        expect(response.body).to include(I18n.t('workout.this_month'))
      end

      it 'shows the current workout plan and upcoming sessions' do
        plan = create(:workout_plan, user: user,
                                     start_date: Date.current,
                                     end_date: 2.weeks.from_now.to_date)
        plan.sessions.create!(
          session_date: Date.current,
          workout_type: :running,
          duration: 45,
          title: 'Easy run'
        )

        get root_path

        expect(response.body).to include(I18n.t('workout_plan.title'))
        expect(response.body).to include('/workout_plans')
        expect(response.body).to include('>1</p>')
      end

      it 'shows the workout plan metric above the progress charts' do
        plan = create(:workout_plan, user: user,
                                     start_date: Date.current,
                                     end_date: 2.weeks.from_now.to_date)
        plan.sessions.create!(
          session_date: Date.current,
          workout_type: :running,
          duration: 45,
          title: 'Easy run'
        )

        get root_path

        expect(response.body).to include(I18n.t('workout_plan.title'))
        expect(response.body).to include('/workout_plans')
        expect(response.body).to include('>1</p>')
      end

      it 'shows workout adherence as a non-clickable dashboard metric' do
        plan = create(:workout_plan, user: user)
        session = create(:workout_plan_session, workout_plan: plan, session_date: plan.start_date)
        create(:running, user: user, workout_plan_session: session, workout_date: session.session_date)

        get root_path

        expect(response.body).to include(I18n.t('workout_plan.adherence'))
        expect(response.body).to include('>100%</p>')
      end

      it 'shows the total number of visible workout plans' do
        create(:workout_plan, user: user,
                              start_date: 1.month.ago.to_date,
                              end_date: 2.weeks.ago.to_date)
        create(:workout_plan, user: user,
                              start_date: Date.current,
                              end_date: 2.weeks.from_now.to_date)

        get root_path

        expect(response.body).to include(I18n.t('workout_plan.title'))
        expect(response.body).to include('fit-stat-value">1</p>')
      end
    end
  end

  describe 'when user prefers lbs and mi' do
    let(:user) { create(:user, weight_unit: Units::WEIGHTS::LBS, distance_unit: Units::DISTANCES::MI) }

    before do
      sign_in user
      create(:weight, user: user, value: 70, weight_unit: Units::WEIGHTS::KG, weight_date: 1.day.ago)
    end

    it 'labels and converts the weight chart in the preferred unit' do
      get root_path

      expect(response.body).to include(I18n.t('weight.chart_label', unit: Units::WEIGHTS::LBS))
      expect(response.body).to include('154.32')
    end

    it 'shows the 30-day trend in the preferred unit' do
      create(:weight, user: user, value: 69, weight_unit: Units::WEIGHTS::KG, weight_date: Date.current)

      get root_path

      expect(response.body).to include(I18n.t('dashboard.weight_decreased', weight: 2.2, unit: Units::WEIGHTS::LBS))
    end
  end

  describe 'when a professional is signed in' do
    it 'shows assigned nutrition clients instead of personal dashboard metrics' do
      nutritionist = create(:user, account_type: :professional,
                                   professional_type: :nutritionist,
                                   country_code: 'BR',
                                   professional_credential: 'CRN',
                                   professional_registration_number: '123')
      client = create(:user, name: 'Assigned Client')
      create(:professional_assignment, client:, nutritionist:)
      diet = create(:diet, user: client, nutritionist:, start_date: Date.current,
                           end_date: 1.month.from_now.to_date)
      sign_in nutritionist

      get root_path

      expect(response).to be_successful
      expect(response.body).to include(I18n.t('professional_dashboard.title'))
      expect(response.body).to include('Assigned Client')
      expect(response.body).to include(I18n.t('professional_dashboard.view_diet'))
      expect(response.body).to include(I18n.t('edit'))
      expect(response.body).to include(diet_path(diet, user_id: client.id))
      expect(response.body).not_to include(I18n.t('dashboard.description'))
    end

    it 'shows a client email linking form' do
      nutritionist = create(:user, account_type: :professional,
                                   professional_type: :nutritionist,
                                   country_code: 'BR',
                                   professional_credential: 'CRN',
                                   professional_registration_number: '123')
      sign_in nutritionist

      get root_path

      expect(response.body).to include(I18n.t('professional_assignment.link_client'))
      expect(response.body).to include(professional_assignments_path)
    end

    it 'links a client by email as the signed-in nutritionist' do
      nutritionist = create(:user, account_type: :professional,
                                   professional_type: :nutritionist,
                                   country_code: 'BR',
                                   professional_credential: 'CRN',
                                   professional_registration_number: '123')
      client = create(:user, name: 'Email Client', email: 'client@example.com')
      sign_in nutritionist

      post professional_assignments_path, params: { email: 'CLIENT@example.com' }

      expect(response).to redirect_to(root_path)
      expect(client.reload.nutritionist).to eq(nutritionist)
      expect(flash[:notice]).to include(client.name)
    end

    it 'shows a remove button with confirmation for assigned clients' do
      nutritionist = create(:user, account_type: :professional,
                                   professional_type: :nutritionist,
                                   country_code: 'BR',
                                   professional_credential: 'CRN',
                                   professional_registration_number: '123')
      client = create(:user, name: 'Assigned Client')
      assignment = create(:professional_assignment, client:, nutritionist:)
      sign_in nutritionist

      get root_path

      expect(response.body).to include(I18n.t('professional_assignment.remove_client'))
      expect(response.body).to include(I18n.t('professional_assignment.remove_confirmation'))
      expect(response.body).to include(professional_assignment_path(assignment))
    end

    it 'removes the client from the signed-in nutritionist' do
      nutritionist = create(:user, account_type: :professional,
                                   professional_type: :nutritionist,
                                   country_code: 'BR',
                                   professional_credential: 'CRN',
                                   professional_registration_number: '123')
      educator = create(:user, account_type: :professional,
                               professional_type: :physical_educator,
                               country_code: 'BR',
                               professional_credential: 'CREF',
                               professional_registration_number: '456')
      client = create(:user, name: 'Assigned Client')
      assignment = create(:professional_assignment, client:, nutritionist:, physical_educator: educator)
      sign_in nutritionist

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to be_nil
      expect(assignment.physical_educator).to eq(educator)
      expect(flash[:notice]).to include(client.name)
    end

    it 'does not remove another professional assignment' do
      nutritionist = create(:user, account_type: :professional,
                                   professional_type: :nutritionist,
                                   country_code: 'BR',
                                   professional_credential: 'CRN',
                                   professional_registration_number: '123')
      other_nutritionist = create(:user, account_type: :professional,
                                         professional_type: :nutritionist,
                                         country_code: 'BR',
                                         professional_credential: 'CRN',
                                         professional_registration_number: '789')
      client = create(:user)
      assignment = create(:professional_assignment, client:, nutritionist: other_nutritionist)
      sign_in nutritionist

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to eq(other_nutritionist)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.unauthorized'))
    end

    it 'does not link a client with an unknown email' do
      nutritionist = create(:user, account_type: :professional,
                                   professional_type: :nutritionist,
                                   country_code: 'BR',
                                   professional_credential: 'CRN',
                                   professional_registration_number: '123')
      sign_in nutritionist

      post professional_assignments_path, params: { email: 'missing@example.com' }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.client_not_found'))
    end

    it 'shows assigned physical educator clients and active workout plans' do
      educator = create(:user, account_type: :professional, professional_type: :physical_educator,
                               country_code: 'BR', professional_credential: 'CREF',
                               professional_registration_number: '456')
      client = create(:user, name: 'Workout Client')
      create(:professional_assignment, client:, physical_educator: educator)
      create(:workout_plan, user: client, physical_educator: educator,
                            start_date: Date.current, end_date: 1.month.from_now.to_date)
      sign_in educator

      get root_path

      expect(response).to be_successful
      expect(response.body).to include(I18n.t('professional_dashboard.title'))
      expect(response.body).to include('Workout Client')
      expect(response.body).to include(I18n.t('professional_dashboard.view_plan'))
      expect(response.body).to include(I18n.t('edit'))
      expect(response.body).not_to include(I18n.t('dashboard.description'))
      expect(response.body).not_to include(I18n.t('training_zones.title'))
    end
  end
end
