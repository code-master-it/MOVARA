# frozen_string_literal: true

class User < ApplicationRecord
  include StravaSyncState
  include TrainingZones

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :weights, dependent: :destroy
  has_many :diets, dependent: :destroy
  has_many :meal_diaries, dependent: :destroy
  has_many :workouts, dependent: :destroy
  has_many :chat_messages, dependent: :destroy
  has_many :context_chat_messages, class_name: 'ChatMessage', foreign_key: :context_user_id,
                                   dependent: :delete_all, inverse_of: :context_user
  has_many :notifications, dependent: :destroy
  has_one :professional_assignment, foreign_key: :client_id, dependent: :destroy,
                                    inverse_of: :client
  has_many :nutritionist_assignments, class_name: 'ProfessionalAssignment',
                                      foreign_key: :nutritionist_id, dependent: :nullify, inverse_of: :nutritionist
  has_many :nutritionist_clients, through: :nutritionist_assignments, source: :client
  has_many :physical_educator_assignments,
           class_name: 'ProfessionalAssignment',
           foreign_key: :physical_educator_id,
           dependent: :nullify,
           inverse_of: :physical_educator
  has_many :physical_educator_clients, through: :physical_educator_assignments, source: :client
  has_many :workout_plans, dependent: :destroy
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

  # A new account starts in the language its owner was browsing in.
  attribute :locale, default: -> { I18n.locale.to_s }

  def current_diet
    diets.order(start_date: :desc, created_at: :desc).first
  end

  encrypts :strava_access_token, deterministic: false
  encrypts :strava_refresh_token, deterministic: false

  validates :email, uniqueness: true
  validates :name, presence: true
  validates :locale, inclusion: { in: I18n.available_locales.map(&:to_s) }
  validates :height, numericality: { greater_than: 0 }, allow_nil: true
  validate :professional_fields_consistent

  enum :weight_unit, { kg: WEIGHTS::KG, lbs: WEIGHTS::LBS }, prefix: true, validate: true
  enum :distance_unit, { km: DISTANCES::KM, mi: DISTANCES::MI }, prefix: true, validate: true
  enum :height_unit, { m: HEIGHTS::M, ft: HEIGHTS::FT, cm: HEIGHTS::CM }, prefix: true, validate: true
  enum :account_type, { free: 0, premium: 1, professional: 2, admin: 3 }, prefix: true, validate: true
  enum :professional_type, { nutritionist: 0, physical_educator: 1 }, prefix: true

  before_validation :parse_height

  WorkoutType::MAPPING.each_key do |workout_type|
    define_method workout_type.to_s do
      workouts.send(workout_type)
    end

    define_method workout_type.to_s.pluralize do
      workouts.send(workout_type)
    end
  end

  # Devise e-mails use the account language, not the browser's.
  def send_devise_notification(notification, *args)
    I18n.with_locale(locale) { super }
  end

  def meal_diary_streak
    @meal_diary_streak ||= MealDiaryStreakPresenter.new(self)
  end

  def valid_nutritionist?
    account_type_professional? && professional_type_nutritionist? && professional_credentials_present?
  end

  def valid_physical_educator?
    account_type_professional? && professional_type_physical_educator? && professional_credentials_present?
  end

  def nutritionist
    professional_assignment&.nutritionist
  end

  def physical_educator
    professional_assignment&.physical_educator
  end

  def current_workout_plan
    workout_plans.order(start_date: :desc, created_at: :desc).first
  end

  def professional_credentials_present?
    country_code.present? && professional_credential.present? && professional_registration_number.present?
  end

  def premium_access?
    account_type_premium? || account_type_professional? || account_type_admin?
  end

  def coach_access?
    account_type_premium? || account_type_professional?
  end

  def strava_access?
    premium_access?
  end

  private

  def professional_fields_consistent
    return unless account_type_professional?

    if professional_type.blank?
      errors.add(:professional_type, :not_selected)
    elsif professional_credentials_present? == false
      errors.add(:base, :credentials_required)
    end
  end

  # Accepts a decimal comma and, in feet, 5'9"; unparseable input is kept so validation reports it.
  def parse_height
    typed = height_before_type_cast
    return unless typed.is_a?(String)

    typed = typed.tr(',', '.')
    typed = FeetAndInches.parse(typed) || typed if height_unit_ft?
    self.height = typed
  end
end
