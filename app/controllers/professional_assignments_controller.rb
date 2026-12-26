# frozen_string_literal: true

class ProfessionalAssignmentsController < ApplicationController
  before_action :authenticate_user!

  def create
    return unauthorized unless professional_user?

    client = find_client
    return self_invitation if client&.id == current_user.id

    response = process_invitation(client)
    return response if response

    redirect_to root_path, notice: t('professional_assignment.invitation_requested')
  end

  def destroy
    assignment = ProfessionalAssignment.find_by(id: params[:id])
    return client_not_found unless assignment

    result = ProfessionalAssignmentRemovalService.new(current_user, assignment).call
    return redirect_to root_path, alert: t('professional_assignment.unauthorized') if result == :unauthorized

    redirect_to root_path, notice: t('professional_assignment.removed', name: assignment.client.name)
  end

  private

  def professional_user?
    current_user.valid_nutritionist? || current_user.valid_physical_educator?
  end

  def find_client
    email = params[:email].to_s.strip
    return if email.blank?

    User.find_by('LOWER(email) = ?', email.downcase)
  end

  def assignment_professional_present?(assignment)
    if current_user.valid_nutritionist?
      assignment.nutritionist_id == current_user.id
    else
      assignment.physical_educator_id == current_user.id
    end
  end

  def client_not_found
    redirect_to root_path, alert: t('professional_assignment.client_not_found')
  end

  def self_assignment
    redirect_to root_path, alert: t('professional_assignment.self_assignment')
  end

  def assignment_belongs_to_current_user?(assignment)
    (current_user.valid_nutritionist? && assignment.nutritionist_id == current_user.id) ||
      (current_user.valid_physical_educator? && assignment.physical_educator_id == current_user.id)
  end

  def unauthorized
    redirect_to root_path, alert: t('professional_assignment.unauthorized')
  end

  def process_invitation(client)
    return unless client

    result = ProfessionalInvitationCreationService.new(current_user, client).call
    occupied_slot_redirect(result)
  end

  def occupied_slot_redirect(result)
    if result == :nutritionist_slot_occupied
      redirect_to root_path, alert: t('professional_assignment.nutritionist_slot_occupied')
    elsif result == :educator_slot_occupied
      redirect_to root_path, alert: t('professional_assignment.physical_educator_slot_occupied')
    end
  end

  def self_invitation
    redirect_to root_path, notice: t('professional_assignment.invitation_requested')
  end
end
