# frozen_string_literal: true

class PendingProfessionalInvitationsQuery
  def initialize(professional)
    @professional = professional
  end

  def call
    relation.pending.includes(:client).order(created_at: :desc)
  end

  private

  def relation
    return @professional.nutritionist_invitations if @professional.valid_nutritionist?
    return @professional.physical_educator_invitations if @professional.valid_physical_educator?

    ProfessionalInvitation.none
  end
end
