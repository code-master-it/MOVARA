# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Public landing page', type: :request do
  it 'is available to visitors' do
    get presentation_path

    expect(response).to be_successful
    expect(presentation_path).to eq('/presentation')
    expect(response.parsed_body.at_css('h1').text).to eq(I18n.t('landing.hero.title'))
    expect(response.body).to include(
      I18n.t('plans.tiers.free'), I18n.t('plans.tiers.premium'), I18n.t('plans.payment_notice')
    )
    expect(response.body).to include(I18n.t('plans.features.tracking'), I18n.t('plans.provisional_price'))
    expect(response.body).to include('data-action="theme-choice#toggle"')
    expect(response.parsed_body.css("main a[href='#{new_user_registration_path}']").size).to eq(5)
    expect(response.parsed_body.at_css("a[href='#{new_user_session_path}']")).to be_present
  end

  it 'is available while signed in' do
    sign_in create(:user)

    get presentation_path

    expect(response).to be_successful
    expect(response.parsed_body.at_css('h1').text).to eq(I18n.t('landing.hero.title'))
    expect(response.body).to include(I18n.t('plans.current_badge'), I18n.t('plans.cta.current'))
    expect(response.parsed_body.at_css("a[href='#{new_user_registration_path}']")).to be_nil
    expect(response.parsed_body.at_css("a[href='#{new_user_session_path}']")).to be_nil
    expect(response.parsed_body.css("a[href='#{root_path}']").size).to eq(3)
  end

  it 'uses English fragment identifiers for section navigation' do
    get presentation_path

    %w[home how-it-works professionals plans].each do |section|
      expect(response.parsed_body.at_css("a[href='##{section}']")).to be_present
      expect(response.parsed_body.at_css("section##{section}")).to be_present
    end
    expect(response.body).not_to match(/(?:href="#|id=")(?:inicio|experiencia|recursos|planos)"/)
  end

  it 'serves its photos from the application' do
    get presentation_path

    expect(response.parsed_body.css('main img').pluck('src')).to be_present.and all(start_with('/assets/landing/'))
  end

  it 'labels the logged day and the dashboard week as sample data' do
    get presentation_path

    %w[.landing-hero .landing-week].each do |block|
      expect(response.parsed_body.at_css(block).text).to include(I18n.t('landing.example'))
    end
  end

  it 'warns that payment is unavailable before showing prices' do
    get presentation_path

    plans = response.parsed_body.at_css('#plans').text
    expect(plans.index(I18n.t('plans.payment_notice'))).to be < plans.index('$')
  end

  %w[en pt-BR es].each do |locale|
    %i[root_path presentation_path].each do |path_helper|
      it "translates #{path_helper} into #{locale} for visitors" do
        get public_send(path_helper), headers: { 'Accept-Language' => locale }

        doc = response.parsed_body
        expect(doc.at_css('html')['lang']).to eq(locale)
        expect(doc.at_css('h1').text).to eq(I18n.t('landing.hero.title', locale: locale))
        expect(doc.at_css('.landing-care__copy p').text)
          .to eq(I18n.t('landing.professionals.description', locale: locale))
        expect(doc.at_css('.landing-plans__notice').text).to include(I18n.t('plans.payment_notice', locale: locale))
        expect(doc.at_css('meta[name=description]')['content'])
          .to eq(I18n.t('landing.meta.description', locale: locale))
        expect(doc.at_css('.landing-day img')['alt'])
          .to eq(I18n.t('landing.hero.morning.image_alt', locale: locale))
        expect(doc.at_css('.landing-theme-toggle')['data-theme-dark-label'])
          .to eq(I18n.t('landing.theme.activate_dark', locale: locale))
        expect(doc.at_css('.landing-theme-toggle')['data-theme-light-label'])
          .to eq(I18n.t('landing.theme.activate_light', locale: locale))
        expect(doc.text).not_to include('Translation missing')
      end
    end

    it "uses the account locale #{locale} on the presentation even when the browser asks for another" do
      sign_in create(:user, locale: locale)
      get presentation_path, headers: { 'Accept-Language' => locale == 'es' ? 'en' : 'es' }

      expect(response.parsed_body.at_css('html')['lang']).to eq(locale)
      expect(response.parsed_body.at_css('h1').text).to eq(I18n.t('landing.hero.title', locale: locale))
      expect(response.parsed_body.at_css('.fit-plan-current').text)
        .to include(I18n.t('plans.cta.current', locale: locale))
      expect(response.parsed_body.at_css('.landing-nav__actions').text)
        .to include(I18n.t('landing.nav.dashboard', locale: locale))
      expect(response.parsed_body.at_css("a[href='#{new_user_registration_path}']")).to be_nil
    end
  end
end
