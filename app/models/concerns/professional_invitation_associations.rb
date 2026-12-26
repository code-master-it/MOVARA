# frozen_string_literal: true

module ProfessionalInvitationAssociations
  extend ActiveSupport::Concern

  included do
    has_many :professional_invitations,
             foreign_key: :client_id,
             inverse_of: :client,
             dependent: :destroy
    has_many :nutritionist_invitations,
             class_name: 'ProfessionalInvitation',
             foreign_key: :nutritionist_id,
             dependent: :destroy,
             inverse_of: :nutritionist
    has_many :physical_educator_invitations,
             class_name: 'ProfessionalInvitation',
             foreign_key: :physical_educator_id,
             dependent: :destroy,
             inverse_of: :physical_educator
  end
end
