# frozen_string_literal: true

class RegistrationsController < Devise::RegistrationsController
  # The confirmation message is written before the redirect, so it needs the language just chosen.
  def update
    super { |user| I18n.locale = user.locale if user.errors.empty? }
  end

  protected

  def after_sign_up_path_for(resource)
    params[:trial] == '1' ? plans_path : super
  end
end
