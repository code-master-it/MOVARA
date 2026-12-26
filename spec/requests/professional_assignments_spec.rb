# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Professional assignments', type: :request do
  def nutritionist(registration_number = '123')
    create(:user,
           account_type: :professional,
           professional_type: :nutritionist,
           country_code: 'BR',
           professional_credential: 'CRN',
           professional_registration_number: registration_number)
  end

  def educator(registration_number = '456')
    create(:user,
           account_type: :professional,
           professional_type: :physical_educator,
           country_code: 'BR',
           professional_credential: 'CREF',
           professional_registration_number: registration_number)
  end

  describe 'POST /professional_assignments' do
    it 'requires a professional account' do
      user = create(:user)
      sign_in user

      post professional_assignments_path, params: { email: 'client@example.com' }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.unauthorized'))
    end

    it 'returns the same generic response for a blank email' do
      professional = nutritionist
      sign_in professional

      post professional_assignments_path, params: { email: '   ' }

      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq(I18n.t('professional_assignment.invitation_requested'))
      expect(flash[:alert]).to be_nil
    end

    it 'returns the same generic response for an unknown email' do
      professional = nutritionist
      sign_in professional

      post professional_assignments_path, params: { email: 'missing@example.com' }

      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq(I18n.t('professional_assignment.invitation_requested'))
      expect(flash[:alert]).to be_nil
    end

    it 'returns the same generic response when inviting themselves' do
      professional = nutritionist
      sign_in professional

      post professional_assignments_path, params: { email: professional.email }

      expect(response).to redirect_to(root_path)
      expect(flash[:notice]).to eq(I18n.t('professional_assignment.invitation_requested'))
      expect(flash[:alert]).to be_nil
    end

    it 'creates a pending invitation by case-insensitive email instead of linking immediately' do
      professional = nutritionist
      client = create(:user, name: 'Nutrition Client', email: 'nutrition@example.com')
      sign_in professional

      post professional_assignments_path, params: { email: 'NUTRITION@example.com' }

      expect(response).to redirect_to(root_path)
      expect(client.reload.nutritionist).to be_nil
      invitation = ProfessionalInvitation.pending.find_by(client:, nutritionist: professional)
      expect(invitation).to be_present
      expect(client.notifications.where(action_type: 'professional_invitation').count).to eq(1)
      expect(flash[:notice]).to eq(I18n.t('professional_assignment.invitation_requested'))
    end

    it 'creates a pending physical educator invitation and preserves an existing nutritionist' do
      professional = educator
      existing_nutritionist = nutritionist('111')
      client = create(:user, name: 'Training Client')
      assignment = create(:professional_assignment, client:, nutritionist: existing_nutritionist)
      sign_in professional

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to eq(existing_nutritionist)
      expect(assignment.physical_educator).to be_nil
      expect(ProfessionalInvitation.pending.find_by(client:, physical_educator: professional)).to be_present
    end

    it 'does not link a physical educator before approval' do
      professional = educator
      existing_nutritionist = nutritionist('111')
      client = create(:user, name: 'Training Client')
      assignment = create(:professional_assignment, client:, nutritionist: existing_nutritionist)
      sign_in professional

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to eq(existing_nutritionist)
      expect(assignment.reload.physical_educator).to be_nil
      expect(ProfessionalInvitation.pending.find_by(client:, physical_educator: professional)).to be_present
    end

    it 'does not create a duplicate pending invitation for the same professional' do
      professional = nutritionist
      client = create(:user)
      create(:professional_invitation, client:, nutritionist: professional)
      sign_in professional

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(ProfessionalInvitation.pending.where(client:, nutritionist: professional).count).to eq(1)
    end

    it 'does not create a nutritionist invitation when that position is occupied' do
      original = nutritionist('123')
      other = nutritionist('789')
      client = create(:user, email: 'occupied-nutrition@example.com')
      create(:professional_assignment, client:, nutritionist: original)
      sign_in other

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(client.reload.nutritionist).to eq(original)
      expect(ProfessionalInvitation.pending.where(client:, nutritionist: other)).not_to exist
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.nutritionist_slot_occupied'))
    end

    it 'keeps an existing direct assignment unchanged' do
      professional = nutritionist
      client = create(:user)
      create(:professional_assignment, client:, nutritionist: professional)
      sign_in professional

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(client.reload.nutritionist).to eq(professional)
      expect(ProfessionalInvitation.pending.where(client:, nutritionist: professional)).not_to exist
    end
  end

  describe 'DELETE /professional_assignments/:id' do
    it 'rejects removing an unknown assignment' do
      sign_in nutritionist

      delete professional_assignment_path(999_999)

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.client_not_found'))
    end

    it 'rejects removing another professional client' do
      professional = nutritionist
      other = nutritionist('789')
      client = create(:user)
      assignment = create(:professional_assignment, client:, nutritionist: other)
      sign_in professional

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to eq(other)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.unauthorized'))
    end

    it 'removes only the nutritionist when an educator remains assigned' do
      professional = nutritionist
      other = educator
      client = create(:user, name: 'Shared Client')
      assignment = create(:professional_assignment, client:, nutritionist: professional, physical_educator: other)
      sign_in professional

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to be_nil
      expect(assignment.physical_educator).to eq(other)
      expect(flash[:notice]).to include(client.name)
    end

    it 'destroys the assignment when the nutritionist is its only professional' do
      professional = nutritionist
      client = create(:user)
      assignment = create(:professional_assignment, client:, nutritionist: professional)
      sign_in professional

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(ProfessionalAssignment.exists?(assignment.id)).to be(false)
      expect(flash[:notice]).to include(client.name)
    end

    it 'removes only the physical educator when a nutritionist remains assigned' do
      professional = educator
      other = nutritionist
      client = create(:user, name: 'Cross Professional Client')
      assignment = create(:professional_assignment, client:, nutritionist: other, physical_educator: professional)
      sign_in professional

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to eq(other)
      expect(assignment.physical_educator).to be_nil
      expect(flash[:notice]).to include(client.name)
    end

    it 'destroys the assignment when the physical educator is its only professional' do
      professional = educator
      client = create(:user)
      assignment = create(:professional_assignment, client:, physical_educator: professional)
      sign_in professional

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(ProfessionalAssignment.exists?(assignment.id)).to be(false)
      expect(flash[:notice]).to include(client.name)
    end

    it 'allows the client to remove the entire assignment' do
      professional = nutritionist
      physical_educator = educator('789')
      client = create(:user)
      assignment = create(:professional_assignment,
                          client:, nutritionist: professional,
                          physical_educator:)
      sign_in client

      delete professional_assignment_path(assignment)

      expect(response).to redirect_to(root_path)
      expect(ProfessionalAssignment.exists?(assignment.id)).to be(false)
      expect(flash[:notice]).to include(client.name)
    end
  end

  describe 'Professional invitations' do
    it 'gives access only after the client accepts' do
      professional = nutritionist
      client = create(:user)
      invitation = create(:professional_invitation, client:, nutritionist: professional)
      sign_in client

      expect(client.reload.nutritionist).to be_nil
      patch accept_professional_invitation_path(invitation)

      expect(response).to redirect_to(notifications_path)
      expect(invitation.reload).to be_accepted
      expect(client.reload.nutritionist).to eq(professional)
    end

    it 'does not give access when the client rejects the invitation' do
      professional = nutritionist
      client = create(:user)
      invitation = create(:professional_invitation, client:, nutritionist: professional)
      sign_in client

      patch reject_professional_invitation_path(invitation)

      expect(response).to redirect_to(notifications_path)
      expect(invitation.reload).to be_rejected
      expect(client.reload.nutritionist).to be_nil
    end

    it 'does not let another user accept an invitation' do
      professional = nutritionist
      client = create(:user)
      other = create(:user)
      invitation = create(:professional_invitation, client:, nutritionist: professional)
      sign_in other

      patch accept_professional_invitation_path(invitation)

      expect(response).to redirect_to(notifications_path)
      expect(invitation.reload).to be_pending
      expect(client.reload.nutritionist).to be_nil
    end
  end
end
