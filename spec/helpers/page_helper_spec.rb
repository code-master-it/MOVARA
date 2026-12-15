# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PageHelper, type: :helper do
  describe '#page_header' do
    it 'renders the title alone' do
      html = Nokogiri::HTML.fragment(helper.page_header('Workouts'))

      expect(html.at_css('header.fit-page-header h1.fit-page-title').text).to eq('Workouts')
      expect(html.at_css('.fit-back-link, .fit-page-subtitle, .fit-page-header__actions')).to be_nil
    end

    it 'renders the back link, subtitle and actions' do
      html = Nokogiri::HTML.fragment(
        helper.page_header('New workout', subtitle: 'Pick a sport', back: ['Workouts', '/workouts']) do
          helper.link_to('Save', '/save')
        end
      )

      expect(html.at_css('a.fit-back-link')['href']).to eq('/workouts')
      expect(html.at_css('a.fit-back-link').text).to eq('Workouts')
      expect(html.at_css('.fit-page-subtitle').text).to eq('Pick a sport')
      expect(html.at_css('.fit-page-header__actions a').text).to eq('Save')
    end
  end

  describe '#period_status' do
    let(:today) { Date.new(2026, 6, 15) }

    it 'tells upcoming, active and ended periods apart' do
      expect(helper.period_status(today + 1, today + 30, today:)).to eq(:upcoming)
      expect(helper.period_status(today, today, today:)).to eq(:active)
      expect(helper.period_status(today - 30, today - 1, today:)).to eq(:ended)
    end
  end

  describe '#period_status_badge' do
    it 'labels the status' do
      badge = helper.period_status_badge(Date.current - 1, Date.current + 1)

      expect(badge).to include('fit-status--active', I18n.t('status.active'))
    end
  end

  describe '#period_range' do
    it 'drops the first year when both dates share it' do
      expect(helper.period_range(Date.new(2026, 3, 1), Date.new(2026, 4, 30))).to eq('Mar 1 – Apr 30, 2026')
    end

    it 'keeps both years across a new year' do
      expect(helper.period_range(Date.new(2026, 12, 1), Date.new(2027, 1, 31))).to eq('Dec 1, 2026 – Jan 31, 2027')
    end
  end
end
