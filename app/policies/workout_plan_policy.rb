# frozen_string_literal: true

class WorkoutPlanPolicy
  attr_reader :user, :plan

  def initialize(user, plan)
    @user = user
    @plan = plan
  end

  def view?
    plan.user == user || user.account_type_admin? ||
      (user.valid_physical_educator? && assigned_to?(plan.user))
  end

  def manage?
    user.valid_physical_educator? && plan.physical_educator == user &&
      assigned_to?(plan.user)
  end

  def create?(target_user)
    user.valid_physical_educator? && target_user.present? &&
      ProfessionalAssignment.exists?(client: target_user, physical_educator: user)
  end

  private

  def assigned_to?(target_user)
    target_user.present? && ProfessionalAssignment.exists?(
      client: target_user,
      physical_educator: user
    )
  end
end
