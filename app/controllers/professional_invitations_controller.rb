# frozen_string_literal: true

class ProfessionalInvitationsController < ApplicationController
  before_action :authenticate_user!

  rescue_from ActiveRecord::RecordNotFound, with: :invitation_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :invitation_slot_occupied

  def accept
    invitation = pending_invitation
    invitation.accept!
    redirect_to notifications_path, notice: t('professional_invitation.accepted', name: invitation.professional_name)
  end

  def reject
    pending_invitation.reject!
    redirect_to notifications_path, notice: t('professional_invitation.rejected')
  end

  def cancel
    sent_invitations.pending.find(params[:id]).cancel!
    redirect_to root_path, notice: t('professional_invitation.cancelled')
  end

  private

  def pending_invitation
    current_user.professional_invitations.pending.find(params[:id])
  end

  def invitation_not_found
    redirect_to notifications_path, alert: t('professional_invitation.not_found')
  end

  def invitation_slot_occupied
    redirect_to notifications_path, alert: t('professional_invitation.slot_occupied')
  end

  def sent_invitations
    if current_user.valid_nutritionist?
      current_user.nutritionist_invitations
    elsif current_user.valid_physical_educator?
      current_user.physical_educator_invitations
    else
      ProfessionalInvitation.none
    end
  end
end
