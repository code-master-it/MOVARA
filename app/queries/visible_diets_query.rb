# frozen_string_literal: true

class VisibleDietsQuery
  def initialize(user)
    @user = user
  end

  def call
    return Diet.all if @user.account_type_admin?

    if @user.valid_nutritionist?
      Diet.where(
        nutritionist: @user,
        user_id: @user.nutritionist_assignments.select(:client_id)
      )
    else
      Diet.where(user: @user)
    end
  end
end
