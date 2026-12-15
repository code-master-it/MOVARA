# frozen_string_literal: true

# Shared page chrome for list and form screens: the page header and the
# status of records that run between two dates (diets, workout plans).
module PageHelper
  # back: [label, path] renders a link above the title.
  # A block renders the page actions on the right of the title.
  def page_header(title, subtitle: nil, back: nil, &actions)
    text = tag.div(class: 'fit-page-header__text') do
      safe_join([page_back_link(back), tag.h1(title, class: 'fit-page-title'),
                 subtitle && tag.p(subtitle, class: 'fit-page-subtitle')].compact)
    end
    actions_html = actions && tag.div(capture(&actions), class: 'fit-page-header__actions')

    tag.header(safe_join([text, actions_html].compact), class: 'fit-page-header')
  end

  def period_status(start_date, end_date, today: Date.current)
    return :upcoming if start_date > today
    return :ended if end_date < today

    :active
  end

  def period_status_badge(start_date, end_date)
    status = period_status(start_date, end_date)
    tag.span(t("status.#{status}"), class: "fit-status fit-status--#{status}")
  end

  def period_range(start_date, end_date)
    start_format = start_date.year == end_date.year ? :month_day : :list
    "#{l(start_date, format: start_format)} – #{l(end_date, format: :list)}"
  end

  private

  def page_back_link(back)
    return if back.blank?

    label, path = back
    link_to(path, class: 'fit-back-link') do
      safe_join([tag.i(class: 'fa fa-arrow-left', aria: { hidden: true }), tag.span(label)])
    end
  end
end
