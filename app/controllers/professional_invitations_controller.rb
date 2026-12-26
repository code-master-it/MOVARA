# frozen_string_literal: true

class ProfessionalInvitationsController < ApplicationController
  before_action :authenticate_user!

  def accept
    invitation = current_user.professional_invitations.pending.find(params[:id])
    invitation.accept!
    redirect_to notifications_path, notice: t('professional_invitation.accepted', name: invitation.professional_name)
  rescue ActiveRecord::RecordNotFound
    redirect_to notifications_path, alert: t('professional_invitation.not_found')
  rescue ActiveRecord::RecordInvalid
    redirect_to notifications_path, alert: t('professional_invitation.slot_occupied')
  end

  def reject
    invitation = current_user.professional_invitations.pending.find(params[:id])
    invitation.reject!
    redirect_to notifications_path, notice: t('professional_invitation.rejected')
  rescue ActiveRecord::RecordNotFound
    redirect_to notifications_path, alert: t('professional_invitation.not_found')
  end

  def cancel
    invitation = sent_invitations.pending.find(params[:id])
    invitation.cancel!
    redirect_to root_path, notice: t('professional_invitation.cancelled')
  rescue ActiveRecord::RecordNotFound
    redirect_to root_path, alert: t('professional_invitation.not_found')
  end

  private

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
