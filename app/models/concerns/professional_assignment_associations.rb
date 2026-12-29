# frozen_string_literal: true

module ProfessionalAssignmentAssociations
  extend ActiveSupport::Concern

  included do
    has_one :professional_assignment, foreign_key: :client_id, dependent: :destroy,
                                      inverse_of: :client
    has_many :nutritionist_assignments, class_name: 'ProfessionalAssignment',
                                        foreign_key: :nutritionist_id, dependent: :nullify,
                                        inverse_of: :nutritionist
    has_many :nutritionist_clients, through: :nutritionist_assignments, source: :client
    has_many :physical_educator_assignments,
             class_name: 'ProfessionalAssignment',
             foreign_key: :physical_educator_id,
             dependent: :nullify,
             inverse_of: :physical_educator
    has_many :physical_educator_clients, through: :physical_educator_assignments, source: :client
  end
end
