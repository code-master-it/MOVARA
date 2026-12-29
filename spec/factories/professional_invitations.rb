# frozen_string_literal: true

FactoryBot.define do
  factory :professional_invitation do
    association :client, factory: :user
    status { :pending }
  end
end
