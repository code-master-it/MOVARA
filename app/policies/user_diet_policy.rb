# frozen_string_literal: true

class UserDietPolicy
  attr_reader :user, :diet

  def initialize(user, diet)
    @user = user
    @diet = diet
  end

  def diet_belongs_to_user?
    user == diet.user
  end

  def view?
    diet_belongs_to_user? || user.account_type_admin? ||
      (user.valid_nutritionist? && assigned_nutritionist_for?(diet.user))
  end

  def manage?
    user.account_type_admin? ||
      (user.valid_nutritionist? && diet.nutritionist == user && assigned_nutritionist_for?(diet.user))
  end

  def create?(target_user)
    user.account_type_admin? ||
      (user.valid_nutritionist? && target_user.present? &&
        ProfessionalAssignment.exists?(client: target_user, nutritionist: user))
  end

  private

  def assigned_nutritionist_for?(target_user)
    target_user.present? && ProfessionalAssignment.exists?(client: target_user, nutritionist: user)
  end
end
