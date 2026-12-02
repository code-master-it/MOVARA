# frozen_string_literal: true

class NutritionistDietsQuery
  def initialize(nutritionist, params = {})
    @nutritionist = nutritionist
    @params = params
  end

  def call
    diets = Diet.where(user_id: @nutritionist.nutritionist_assignments.select(:client_id))
    selected_client_id = @params[:user_id]
    return diets if selected_client_id.blank?

    assigned = ProfessionalAssignment.exists?(
      nutritionist_id: @nutritionist.id,
      client_id: selected_client_id
    )

    assigned ? diets.where(user_id: selected_client_id) : Diet.none
  end
end
