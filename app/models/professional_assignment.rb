# frozen_string_literal: true

class ProfessionalAssignment < ApplicationRecord
  belongs_to :client, class_name: 'User', inverse_of: :professional_assignment
  belongs_to :nutritionist, class_name: 'User', optional: true
  belongs_to :physical_educator, class_name: 'User', optional: true

  validate :professionals_are_valid
  validate :not_self_assigned

  def remove_by_client!
    destroy!
  end

  def remove_professional!(professional)
    if professional.valid_nutritionist?
      self.nutritionist = nil
    elsif professional.valid_physical_educator?
      self.physical_educator = nil
    end

    return destroy! if nutritionist_id.blank? && physical_educator_id.blank?

    save!
  end

  private

  def professionals_are_valid
    errors.add(:nutritionist, :invalid_nutritionist) if nutritionist.present? && !nutritionist.valid_nutritionist?
    return unless physical_educator.present? && !physical_educator.valid_physical_educator?

    errors.add(:physical_educator, :invalid_physical_educator)
  end

  def not_self_assigned
    errors.add(:base, :self_assigned) if
      [nutritionist_id, physical_educator_id].compact.include?(client_id)
  end
end
