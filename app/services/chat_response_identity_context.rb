# frozen_string_literal: true

class ChatResponseIdentityContext
  def initialize(user)
    @user = user
  end

  def call
    ["Name: #{user.name}", "Email: #{user.email}", *unit_lines]
  end

  private

  attr_reader :user

  def unit_lines
    preferred_units = [user.weight_unit, user.distance_unit, user.height_unit].join(', ')

    ["Weight Unit Preference: #{user.weight_unit}",
     "Distance Unit Preference: #{user.distance_unit}",
     "Height Unit Preference: #{user.height_unit}",
     'Instruction to Assistant: The weight, diet and workout history below is provided with the exact unit ' \
     'each record was saved in. You MUST convert where necessary and ALWAYS write recommendations, goals, ' \
     "stats and text using the user's preferred units (#{preferred_units})."]
  end
end
