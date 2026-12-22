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

    it 'rejects a blank email' do
      professional = nutritionist
      sign_in professional

      post professional_assignments_path, params: { email: '   ' }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.client_not_found'))
    end

    it 'rejects an unknown email' do
      professional = nutritionist
      sign_in professional

      post professional_assignments_path, params: { email: 'missing@example.com' }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.client_not_found'))
    end

    it 'rejects linking the professional to themselves' do
      professional = nutritionist
      sign_in professional

      post professional_assignments_path, params: { email: professional.email }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.self_assignment'))
    end

    it 'links a client to a nutritionist by case-insensitive email' do
      professional = nutritionist
      client = create(:user, name: 'Nutrition Client', email: 'nutrition@example.com')
      sign_in professional

      post professional_assignments_path, params: { email: 'NUTRITION@example.com' }

      expect(response).to redirect_to(root_path)
      expect(client.reload.nutritionist).to eq(professional)
      expect(flash[:notice]).to include(client.name)
    end

    it 'links a client to a physical educator and preserves an existing nutritionist' do
      professional = educator
      existing_nutritionist = nutritionist('111')
      client = create(:user, name: 'Training Client')
      assignment = create(:professional_assignment, client:, nutritionist: existing_nutritionist)
      sign_in professional

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(assignment.reload.nutritionist).to eq(existing_nutritionist)
      expect(assignment.physical_educator).to eq(professional)
    end

    it 'allows the same nutritionist to link an existing client repeatedly' do
      professional = nutritionist
      client = create(:user)
      create(:professional_assignment, client:, nutritionist: professional)
      sign_in professional

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(client.reload.nutritionist).to eq(professional)
      expect(flash[:notice]).to include(client.name)
    end

    it 'rejects replacing an occupied nutritionist position' do
      original = nutritionist('123')
      other = nutritionist('789')
      client = create(:user, email: 'occupied-nutrition@example.com')
      create(:professional_assignment, client:, nutritionist: original)
      sign_in other

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(client.reload.nutritionist).to eq(original)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.nutritionist_slot_occupied'))
    end

    it 'rejects replacing an occupied physical educator position' do
      original = educator('456')
      other = educator('789')
      client = create(:user, email: 'occupied-educator@example.com')
      create(:professional_assignment, client:, physical_educator: original)
      sign_in other

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(client.reload.physical_educator).to eq(original)
      expect(flash[:alert]).to eq(I18n.t('professional_assignment.physical_educator_slot_occupied'))
    end

    it 'reports a validation error when an assignment cannot be saved' do
      professional = nutritionist
      client = create(:user, email: 'invalid-assignment@example.com')
      assignment = ProfessionalAssignment.new(client:, nutritionist: professional)
      sign_in professional

      assignment.errors.add(:base, 'Could not assign client')
      allow(ProfessionalAssignment).to receive(:find_or_initialize_by).and_return(assignment)
      allow(assignment).to receive(:save).and_return(false)

      post professional_assignments_path, params: { email: client.email }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq('Could not assign client')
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
  end
end
