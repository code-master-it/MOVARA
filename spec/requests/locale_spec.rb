# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Locale', type: :request do
  def html_lang
    response.body[/<html lang="([^"]+)"/, 1]
  end

  describe 'before signing in' do
    {
      'pt-BR,pt;q=0.9,en;q=0.8' => 'pt-BR',
      'pt-PT' => 'pt-BR',
      'es-MX,es;q=0.9' => 'es',
      'fr-FR,es;q=0.8' => 'es',
      'en-US,pt;q=0.5' => 'en',
      'fr-FR' => 'en',
      '*' => 'en',
      nil => 'en'
    }.each do |header, locale|
      it "uses #{locale} when the browser asks for #{header.inspect}" do
        get new_user_session_path, headers: { 'Accept-Language' => header }.compact

        expect(html_lang).to eq(locale)
      end
    end

    it 'translates the sign-in failure messages' do
      user = create(:user)

      post user_session_path, params: { user: { email: user.email, password: 'wrong' } },
                              headers: { 'Accept-Language' => 'pt-BR' }

      expect(response.body).to include(I18n.t('devise.failure.invalid', authentication_keys: 'E-mail',
                                                                        locale: :'pt-BR'))
    end

    it 'asks a visitor to sign in using the browser language' do
      get weights_path, headers: { 'Accept-Language' => 'es' }

      expect(flash[:alert]).to eq(I18n.t('devise.failure.unauthenticated', locale: :es))
    end

    it 'saves the browser language on the new account' do
      post user_registration_path,
           params: { user: { name: 'Ana', email: 'ana@example.com', password: 'password123',
                             password_confirmation: 'password123' } },
           headers: { 'Accept-Language' => 'es-AR' }

      expect(User.find_by(email: 'ana@example.com').locale).to eq('es')
    end
  end

  describe 'signed in' do
    let(:user) { create(:user, locale: 'pt-BR', account_type: :premium) }

    before { sign_in user }

    it 'prefers the account language over the browser' do
      get root_path, headers: { 'Accept-Language' => 'es' }

      expect(html_lang).to eq('pt-BR')
    end

    it 'shows the not found page in the account language' do
      get edit_workout_path(0)

      expect(response).to have_http_status(:not_found)
      expect(html_lang).to eq('pt-BR')
    end

    it 'answers coach errors in the account language' do
      get chat_responses_path, params: { prompt: '' }

      expect(response.parsed_body['error']).to eq('A mensagem não pode ficar em branco')
    end

    it 'gives the coach page its error messages in the account language' do
      get chats_path

      expect(response.body).to include(
        'data-chat-request-failed-value="Não foi possível gerar uma resposta. Tente novamente."'
      )
    end

    it 'does not leak the language to the next request' do
      get root_path
      sign_out user
      get new_user_session_path

      expect(html_lang).to eq('en')
      expect(I18n.locale).to eq(:en)
    end

    it 'changes the language from the account page and confirms it in the new one' do
      patch user_registration_path, params: { user: { locale: 'es', current_password: 'password123' } }

      expect(user.reload.locale).to eq('es')
      follow_redirect!
      expect(html_lang).to eq('es')
      expect(response.body).to include(I18n.t('devise.registrations.updated', locale: :es))
    end

    it 'rejects a language the app does not have' do
      patch user_registration_path, params: { user: { locale: 'fr', current_password: 'password123' } }

      expect(user.reload.locale).to eq('pt-BR')
      expect(html_lang).to eq('pt-BR')
    end

    it 'accepts and shows the height with a decimal comma' do
      patch user_registration_path, params: { user: { height: '1,75', current_password: 'password123' } }
      get edit_user_registration_path

      expect(user.reload.height).to eq(1.75)
      expect(response.body).to include('value="1,75"')
    end

    it 'converts a height typed with a decimal comma' do
      get unit_conversions_convert_path, params: { value: '1,75', from_unit: 'm', to_unit: 'cm', type: 'height' }

      expect(response.parsed_body).to eq('value' => 175.0, 'display' => '175,0')
    end

    it 'keeps number inputs with a decimal point, the only format browsers accept' do
      weight = create(:weight, user: user, value: 82.5)
      diet = create(:diet, user: user, initial_weight: 82.5)
      create(:meal, diet: diet)

      [edit_diet_path(diet), new_weight_path, training_zones_path, new_workout_path].each do |path|
        get path
        inputs = response.parsed_body.css('input[type=number][value]').pluck('value')

        expect(inputs.grep(/,/)).to be_empty, path
      end
      get weights_path
      expect(response.body).to include("82,5 #{weight.weight_unit}")
    end

    it 'shows the dashboard numbers with a decimal comma' do
      create(:weight, user: user, value: 70.5, weight_date: 20.days.ago.to_date)
      create(:weight, user: user, value: 68.6, weight_date: Date.current)

      get root_path
      main = response.parsed_body.at_css('main')
      main.css('script, .fit-user-menu__version').remove
      text = main.text

      expect(text).to include('-1,9 kg', '18,5')
      expect(text).not_to match(/\d\.\d/)
    end

    it 'shows validation errors in the account language' do
      post weights_path, params: { weight: { value: '', weight_date: '' } }

      expect(response.body).to include('Peso não pode ficar em branco')
    end

    it 'sends the password e-mail in the account language' do
      sign_out user

      post user_password_path, params: { user: { email: user.email } }, headers: { 'Accept-Language' => 'es' }

      expect(ActionMailer::Base.deliveries.last.subject)
        .to eq(I18n.t('devise.mailer.reset_password_instructions.subject', locale: :'pt-BR'))
    end
  end

  %w[en pt-BR es].each do |locale|
    context "with every page in #{locale}" do
      let(:user) { create(:user, locale: locale, account_type: :premium) }
      let(:diet) { create(:diet, user: user) }

      before do
        sign_in user
        create(:meal, diet: diet)
        create(:weight, user: user, weight_date: 8.days.ago.to_date)
        create(:running, user: user, average_heart_rate: 140, workout_date: Date.current)
        create(:martial_arts, user: user, workout_date: 1.day.ago.to_date)
        create(:meal_diary, user: user, diary_date: Date.current)
        create(:chat_message, user: user)
      end

      it 'renders without missing translations' do
        paths = [root_path, weights_path, new_weight_path, diets_path, diet_path(diet), meals_path,
                 meal_path(diet.meals.first), meal_diaries_path, new_meal_diary_path,
                 meal_diary_path(user.meal_diaries.first), workouts_path, new_workout_path,
                 edit_workout_path(user.workouts.first), workout_plans_path, training_zones_path, plans_path,
                 notifications_path, chats_path, edit_user_registration_path]

        paths.each do |path|
          get path

          expect(response).to be_successful, path
          expect(html_lang).to eq(locale), path
          expect(response.body).not_to match(/translation[ _]missing/i), path
        end
      end

      it 'renders the pages of a professional' do
        educator = create(:user, locale: locale, account_type: :professional, professional_type: :physical_educator,
                                 country_code: 'BR', professional_credential: 'CREF',
                                 professional_registration_number: '1')
        create(:professional_assignment, client: user, physical_educator: educator, nutritionist: nil)
        plan = create(:workout_plan, user: user, physical_educator: educator)
        session = create(:workout_plan_session, workout_plan: plan)
        sign_out user
        sign_in educator

        [root_path, workout_plans_path, workout_plan_path(plan), edit_workout_plan_path(plan),
         new_workout_plan_path(user_id: user.id), workout_plan_session_path(plan, session)].each do |path|
          get path

          expect(response).to be_successful, path
          expect(html_lang).to eq(locale), path
        end
      end
    end
  end
end
