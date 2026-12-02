# frozen_string_literal: true

class VisibleDietsQuery
  def initialize(user)
    @user = user
  end

  def call
    if @user.account_type_admin?
      Diet.all
    elsif @user.valid_nutritionist?
      Diet.where(nutritionist: @user)
          .where(user_id: @user.nutritionist_assignments.select(:client_id))
    else
      Diet.where(user: @user)
    end
  end
end
