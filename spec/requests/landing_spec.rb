# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Public landing page', type: :request do
  it 'is available to visitors' do
    get presentation_path

    expect(response).to be_successful
    expect(presentation_path).to eq('/presentation')
    expect(response.body).to include('Sua evolução.')
    expect(response.body).to include(
      I18n.t('plans.tiers.free'), I18n.t('plans.tiers.premium'), I18n.t('plans.payment_notice')
    )
    expect(response.body).to include('href="/plans"', I18n.t('plans.features.tracking'))
    expect(response.body).to include('data-action="theme-choice#toggle"')
  end

  it 'is available while signed in' do
    sign_in create(:user)

    get presentation_path

    expect(response).to be_successful
    expect(response.body).to include('Sua evolução.')
    expect(response.body).to include(I18n.t('plans.current_badge'), 'Ver meu plano')
  end

  it 'uses English fragment identifiers for section navigation' do
    get presentation_path

    %w[home experience features plans].each do |section|
      expect(response.parsed_body.at_css("a[href='##{section}']")).to be_present
      expect(response.parsed_body.at_css("section##{section}")).to be_present
    end
    expect(response.body).not_to match(/(?:href="#|id=")(?:inicio|experiencia|recursos|planos)"/)
  end

  it 'shows an illustrative dashboard preview' do
    get presentation_path

    expect(response.body).to include(
      'landing-product__frame', 'Consistência ao longo do tempo', 'PRÉVIA ILUSTRATIVA',
      'nutricionistas e educadores físicos', 'planos alimentares e de treino personalizados'
    )
  end
end
