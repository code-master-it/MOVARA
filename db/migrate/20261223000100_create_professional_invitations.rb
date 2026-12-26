# frozen_string_literal: true

class CreateProfessionalInvitations < ActiveRecord::Migration[8.0]
  def change
    create_professional_invitations_table
    add_pending_indexes
  end

  private

  def create_professional_invitations_table
    create_table :professional_invitations do |t|
      t.references :client, null: false, foreign_key: { to_table: :users }
      t.references :nutritionist, null: true, foreign_key: { to_table: :users }
      t.references :physical_educator, null: true, foreign_key: { to_table: :users }
      t.string :status, null: false, default: 'pending'
      t.datetime :responded_at

      t.timestamps
    end

    add_index :professional_invitations, %i[client_id status]
  end

  def add_pending_indexes
    add_index :professional_invitations, %i[client_id nutritionist_id],
              unique: true,
              where: "nutritionist_id IS NOT NULL AND status = 'pending'",
              name: 'index_pending_nutritionist_invitations'
    add_index :professional_invitations, %i[client_id physical_educator_id],
              unique: true,
              where: "physical_educator_id IS NOT NULL AND status = 'pending'",
              name: 'index_pending_educator_invitations'
  end
end
