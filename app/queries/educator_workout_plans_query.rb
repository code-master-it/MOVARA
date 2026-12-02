# frozen_string_literal: true

class EducatorWorkoutPlansQuery
  def initialize(educator, params = {})
    @educator = educator
    @params = params
  end

  def call
    plans = WorkoutPlan.where(physical_educator: @educator)
    selected_client_id = @params[:user_id]
    return plans if selected_client_id.blank?

    assigned = ProfessionalAssignment.exists?(
      physical_educator_id: @educator.id,
      client_id: selected_client_id
    )

    assigned ? plans.where(user_id: selected_client_id) : WorkoutPlan.none
  end
end
