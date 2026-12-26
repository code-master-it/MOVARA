# frozen_string_literal: true

class ProfessionalAssignmentsController < ApplicationController
  before_action :authenticate_user!

  def create
    return unauthorized unless professional_user?

    client = find_client

    if client
      if client.id == current_user.id
        notice = t('professional_assignment.invitation_requested')
        return redirect_to root_path, notice:
      end

      create_invitation(client)
    end

    redirect_to root_path, notice: t('professional_assignment.invitation_requested')
  end

  def destroy
    assignment = ProfessionalAssignment.find_by(id: params[:id])
    return client_not_found unless assignment

    if assignment.client_id == current_user.id
      remove_assignment_by_client(assignment)
    elsif assignment_belongs_to_current_user?(assignment)
      remove_current_professional(assignment)
    else
      return redirect_to root_path, alert: t('professional_assignment.unauthorized')
    end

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

  def create_invitation(client)
    assignment = ProfessionalAssignment.find_by(client:)
    return if occupied_slot?(assignment)

    existing = if current_user.valid_nutritionist?
                 ProfessionalInvitation.pending.find_by(client:, nutritionist: current_user)
               else
                 ProfessionalInvitation.pending.find_by(client:, physical_educator: current_user)
               end
    return if existing

    return if assignment && assignment_professional_present?(assignment)

    invitation = ProfessionalInvitation.new(client:)
    assign_professional(invitation)

    return unless invitation.save

    client.notifications.find_or_create_by!(
      action_type: 'professional_invitation',
      action_key: "professional_invitation-#{invitation.id}"
    ) do |notification|
      notification.category = :invitation
      notification.title = t('professional_invitation.notification_title')
      notification.body = t('professional_invitation.notification_body', name: current_user.name)
    end
  end

  def occupied_slot?(assignment)
    return false unless assignment

    if current_user.valid_nutritionist?
      assignment.nutritionist_id.present? && assignment.nutritionist_id != current_user.id
    else
      assignment.physical_educator_id.present? && assignment.physical_educator_id != current_user.id
    end
  end

  def assignment_professional_present?(assignment)
    if current_user.valid_nutritionist?
      assignment.nutritionist_id == current_user.id
    else
      assignment.physical_educator_id == current_user.id
    end
  end

  def unauthorized
    redirect_to root_path, alert: t('professional_assignment.unauthorized')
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

  def remove_current_professional(assignment)
    if current_user.valid_nutritionist?
      assignment.nutritionist = nil
    elsif current_user.valid_physical_educator?
      assignment.physical_educator = nil
    end

    if assignment.nutritionist_id || assignment.physical_educator_id
      assignment.save!
    else
      assignment.destroy!
    end
  end

  def remove_assignment_by_client(assignment)
    assignment.destroy!
  end

  def assign_professional(invitation)
    if current_user.valid_nutritionist?
      invitation.nutritionist = current_user
    elsif current_user.valid_physical_educator?
      invitation.physical_educator = current_user
    end
  end
end
