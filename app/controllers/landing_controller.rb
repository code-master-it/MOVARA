# frozen_string_literal: true

class LandingController < ApplicationController
  layout 'marketing'

  def index
    assign_landing_page_data
  end
end
