# frozen_string_literal: true

class ProfessionalAssignmentsController < ApplicationController
  before_action :authenticate_user!

  def create
    return unauthorized unless professional_user?

    client = find_client
    return client_not_found unless client
    return self_assignment if client.id == current_user.id

    save_assignment(client)
  end

  def destroy
    assignment = ProfessionalAssignment.find_by(id: params[:id])
    return client_not_found unless assignment

    unless assignment_belongs_to_current_user?(assignment)
      return redirect_to root_path, alert: t('professional_assignment.unauthorized')
    end

    remove_current_professional(assignment)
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

  def save_assignment(client)
    assignment = ProfessionalAssignment.find_or_initialize_by(client:)

    return redirect_to root_path, alert: occupied_slot_message if professional_slot_occupied?(assignment)

    assign_professional(assignment)

    if assignment.save
      redirect_to root_path, notice: t('professional_assignment.linked', name: client.name)
    else
      redirect_to root_path, alert: assignment.errors.full_messages.to_sentence
    end
  end

  def professional_slot_occupied?(assignment)
    if current_user.valid_nutritionist?
      assignment.nutritionist_id.present? && assignment.nutritionist_id != current_user.id
    elsif current_user.valid_physical_educator?
      assignment.physical_educator_id.present? && assignment.physical_educator_id != current_user.id
    else
      false
    end
  end

  def occupied_slot_message
    if current_user.valid_nutritionist?
      t('professional_assignment.nutritionist_slot_occupied')
    else
      t('professional_assignment.physical_educator_slot_occupied')
    end
  end

  def assign_professional(assignment)
    if current_user.valid_nutritionist?
      assignment.nutritionist = current_user
    elsif current_user.valid_physical_educator?
      assignment.physical_educator = current_user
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
end
