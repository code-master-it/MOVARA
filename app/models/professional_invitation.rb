# frozen_string_literal: true

class ProfessionalInvitation < ApplicationRecord
  belongs_to :client, class_name: 'User', inverse_of: :professional_invitations
  belongs_to :nutritionist, class_name: 'User', optional: true
  belongs_to :physical_educator, class_name: 'User', optional: true

  enum :status, { pending: 'pending', accepted: 'accepted', rejected: 'rejected', cancelled: 'cancelled' },
       validate: true

  validate :exactly_one_professional
  validate :professional_is_valid
  validate :not_self_invitation

  def professional
    nutritionist || physical_educator
  end

  def professional_name
    professional&.name
  end

  def accept!
    transaction do
      lock!
      validate_acceptance!
      assignment = find_or_create_assignment
      assign_professional(assignment)
      assignment.save!
      update!(status: :accepted, responded_at: Time.current)
    end
  end

  def validate_acceptance!
    raise ActiveRecord::RecordInvalid, self unless pending?

    assignment = ProfessionalAssignment.find_or_initialize_by(client:)
    return unless slot_occupied?(assignment)

    errors.add(:base, 'The professional position is already assigned')
    raise ActiveRecord::RecordInvalid, self
  end

  def find_or_create_assignment
    ProfessionalAssignment.find_or_initialize_by(client:)
  end

  def reject!
    update!(status: :rejected, responded_at: Time.current) if pending?
  end

  def cancel!
    update!(status: :cancelled, responded_at: Time.current) if pending?
  end

  private

  def exactly_one_professional
    return unless [nutritionist_id, physical_educator_id].compact.size != 1

    errors.add(:base, 'must invite exactly one professional')
  end

  def professional_is_valid
    if nutritionist_id.present? && !nutritionist.valid_nutritionist?
      errors.add(:nutritionist, 'must be a valid nutritionist')
    end
    return unless physical_educator_id.present? && !physical_educator.valid_physical_educator?

    errors.add(:physical_educator, 'must be a valid physical educator')
  end

  def not_self_invitation
    errors.add(:base, 'cannot invite yourself') if client_id == professional&.id
  end

  def slot_occupied?(assignment)
    if nutritionist_id.present?
      assignment.nutritionist_id.present? && assignment.nutritionist_id != nutritionist_id
    else
      assignment.physical_educator_id.present? && assignment.physical_educator_id != physical_educator_id
    end
  end

  def assign_professional(assignment)
    if nutritionist_id.present?
      assignment.nutritionist = nutritionist
    else
      assignment.physical_educator = physical_educator
    end
  end
end
