# frozen_string_literal: true

class Diet < ApplicationRecord
  belongs_to :user
  belongs_to :nutritionist, class_name: 'User', optional: true
  has_many :meals, dependent: :destroy

  validates :initial_weight, presence: true
  validates :target_weight, presence: true
  validates :start_date, presence: true
  validates :end_date, presence: true
  validates :initial_weight, numericality: { greater_than: 0 }
  validates :target_weight, numericality: { greater_than: 0 }
  validates :end_date, date: { after_or_equal_to: :start_date }
  enum :weight_unit, { kg: WEIGHTS::KG, lbs: WEIGHTS::LBS }, prefix: true, validate: true

  accepts_nested_attributes_for :meals, reject_if: :all_blank, allow_destroy: true

  scope :authorized_user, ->(user) { where(user_id: user.id) }
  scope :active_on, ->(date) { where(start_date: ..date, end_date: date..) }
  scope :active, -> { active_on(Date.current) }

  normalizes :initial_weight, :target_weight,
             with: ->(weight) { weight&.round(1) }
end
