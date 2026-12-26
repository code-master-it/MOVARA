# frozen_string_literal: true

class ProfessionalInvitationCreationService
  def initialize(professional, client)
    @professional = professional
    @client = client
  end

  def call
    assignment = ProfessionalAssignment.find_by(client: @client)
    return occupied_slot_result(assignment) if occupied_slot?(assignment)
    return :existing if existing_invitation?(assignment)

    create_invitation
  end

  private

  def occupied_slot?(assignment)
    return false unless assignment

    nutritionist_slot_occupied?(assignment) || educator_slot_occupied?(assignment)
  end

  def nutritionist_slot_occupied?(assignment)
    @professional.valid_nutritionist? && assignment.nutritionist_id.present? &&
      assignment.nutritionist_id != @professional.id
  end

  def educator_slot_occupied?(assignment)
    @professional.valid_physical_educator? && assignment.physical_educator_id.present? &&
      assignment.physical_educator_id != @professional.id
  end

  def existing_invitation?(assignment)
    return true if assignment && assignment_professional_present?(assignment)

    pending_invitations.exists?(client: @client)
  end

  def assignment_professional_present?(assignment)
    if @professional.valid_nutritionist?
      assignment.nutritionist_id == @professional.id
    else
      assignment.physical_educator_id == @professional.id
    end
  end

  def pending_invitations
    if @professional.valid_nutritionist?
      ProfessionalInvitation.pending.where(nutritionist: @professional)
    else
      ProfessionalInvitation.pending.where(physical_educator: @professional)
    end
  end

  def create_invitation
    invitation = ProfessionalInvitation.new(client: @client)
    assign_professional(invitation)
    return unless invitation.save

    create_notification(invitation)
  end

  def assign_professional(invitation)
    if @professional.valid_nutritionist?
      invitation.nutritionist = @professional
    else
      invitation.physical_educator = @professional
    end
  end

  def create_notification(invitation)
    @client.notifications.find_or_create_by!(
      action_type: 'professional_invitation',
      action_key: "professional_invitation-#{invitation.id}"
    ) do |notification|
      notification.category = :invitation
    end
  end

  def occupied_slot_result(assignment)
    return :nutritionist_slot_occupied if nutritionist_slot_occupied?(assignment)

    :educator_slot_occupied
  end
end
