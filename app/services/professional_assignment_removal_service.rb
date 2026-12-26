# frozen_string_literal: true

class ProfessionalAssignmentRemovalService
  def initialize(actor, assignment)
    @actor = actor
    @assignment = assignment
  end

  def call
    return :removed_by_client if remove_by_client?
    return :removed_by_professional if remove_by_professional?

    :unauthorized
  end

  private

  def remove_by_client?
    return false unless @assignment.client_id == @actor.id

    @assignment.remove_by_client!
    true
  end

  def remove_by_professional?
    return false unless professional_belongs_to_assignment?

    @assignment.remove_professional!(@actor)
    true
  end

  def professional_belongs_to_assignment?
    (@actor.valid_nutritionist? && @assignment.nutritionist_id == @actor.id) ||
      (@actor.valid_physical_educator? && @assignment.physical_educator_id == @actor.id)
  end
end
