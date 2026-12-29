# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Public landing page', type: :request do
  it 'is available to visitors' do
    get presentation_path

    expect(response).to be_successful
    expect(presentation_path).to eq('/presentation')
    expect(response.body).to include(I18n.t('landing.hero.title.line3'))
    expect(response.body).to include(
      I18n.t('plans.tiers.free'), I18n.t('plans.tiers.premium'), I18n.t('plans.payment_notice')
    )
    expect(response.body).to include('href="/plans"', I18n.t('plans.features.tracking'))
    expect(response.body).to include('data-action="theme-choice#toggle"')
    expect(response.parsed_body.css("a[href='#{new_user_registration_path}']").size).to eq(3)
    expect(response.parsed_body.at_css("a[href='#{new_user_session_path}']")).to be_present
  end

  it 'is available while signed in' do
    sign_in create(:user)

    get presentation_path

    expect(response).to be_successful
    expect(response.body).to include(I18n.t('landing.hero.title.line3'))
    expect(response.body).to include(I18n.t('plans.current_badge'), I18n.t('landing.plans.view_current'))
    expect(response.parsed_body.at_css("a[href='#{new_user_registration_path}']")).to be_nil
    expect(response.parsed_body.at_css("a[href='#{new_user_session_path}']")).to be_nil
    expect(response.parsed_body.css("a[href='#{root_path}']").size).to eq(3)
  end

  it 'uses English fragment identifiers for section navigation' do
    get presentation_path

    %w[home experience features plans].each do |section|
      expect(response.parsed_body.at_css("a[href='##{section}']")).to be_present
      expect(response.parsed_body.at_css("section##{section}")).to be_present
    end
    expect(response.body).not_to match(/(?:href="#|id=")(?:inicio|experiencia|recursos|planos)"/)
  end

  it 'serves its photos from the application' do
    get presentation_path

    expect(response.parsed_body.css('img').pluck('src')).to be_present.and all(start_with('/assets/landing/'))
  end

  it 'shows an illustrative dashboard preview' do
    get presentation_path

    expect(response.body).to include(
      'landing-product__frame', I18n.t('landing.product.chart_title'), I18n.t('landing.product.disclaimer'),
      I18n.t('landing.professionals.description')
    )
  end

  %w[en pt-BR es].each do |locale|
    %i[root_path presentation_path].each do |path_helper|
      it "translates #{path_helper} into #{locale} for visitors" do
        get public_send(path_helper), headers: { 'Accept-Language' => locale }

        doc = response.parsed_body
        expect(doc.at_css('html')['lang']).to eq(locale)
        expect(doc.at_css('h1').text).to include(I18n.t('landing.hero.title.line3', locale: locale))
        expect(doc.at_css('.landing-professionals__copy p').text)
          .to eq(I18n.t('landing.professionals.description', locale: locale))
        expect(doc.at_css('.landing-plans__notice').text).to include(I18n.t('plans.payment_notice', locale: locale))
        expect(doc.at_css('meta[name=description]')['content'])
          .to eq(I18n.t('landing.meta.description', locale: locale))
        expect(doc.at_css('.landing-photo--main img')['alt'])
          .to eq(I18n.t('landing.hero.main_image_alt', locale: locale))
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
      expect(response.parsed_body.at_css('h1').text).to include(I18n.t('landing.hero.title.line1', locale: locale))
      expect(response.parsed_body.at_css('.landing-plan--current').text)
        .to include(I18n.t('landing.plans.view_current', locale: locale))
      expect(response.parsed_body.at_css('.landing-nav__actions').text)
        .to include(I18n.t('landing.nav.dashboard', locale: locale))
      expect(response.parsed_body.at_css("a[href='#{new_user_registration_path}']")).to be_nil
    end
  end
end
