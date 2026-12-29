# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Pagy::Backend

  before_action :set_locale
  before_action :configure_permitted_parameters, if: :devise_controller?
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  protected

  def assign_landing_page_data
    @tiers = PlansController::PLANS_CATALOG.group_by { |plan| plan[:tier] }
    @current_tier = current_user&.account_type&.to_sym
  end

  def render_landing_page
    assign_landing_page_data
    render 'landing/index', layout: 'marketing'
  end

  def configure_permitted_parameters
    permit_sign_up_parameters
    permit_account_update_parameters
  end

  def permit_sign_up_parameters
    devise_parameter_sanitizer.permit(:sign_up) do |user|
      user.permit(*registration_attributes, *unit_preference_attributes)
    end
  end

  def permit_account_update_parameters
    devise_parameter_sanitizer.permit(:account_update) do |user|
      user.permit(*account_update_attributes, *unit_preference_attributes)
    end
  end

  def registration_attributes
    %i[name email password password_confirmation height account_type professional_type country_code
       professional_credential professional_registration_number]
  end

  def account_update_attributes
    %i[name email locale password current_password height account_type professional_type country_code
       professional_credential professional_registration_number]
  end

  def unit_preference_attributes
    %i[weight_unit distance_unit height_unit]
  end

  private

  def set_locale
    I18n.locale = current_user&.locale || browser_locale
  end

  # Matches on the language alone, so pt-PT gets pt-BR and es-MX gets es.
  # shortcut: trusts the header order and ignores q-values; browsers already send it sorted.
  def browser_locale
    languages = request.headers['Accept-Language'].to_s.downcase.scan(/(?:\A|,)\s*([a-z]{2})/).flatten
    supported = I18n.available_locales.index_by { |locale| locale.to_s.first(2) }

    supported.values_at(*languages).compact.first || I18n.default_locale
  end

  def render_not_found
    respond_to do |format|
      format.html { render 'errors/not_found', status: :not_found }
      format.any  { head :not_found }
    end
  end
end
