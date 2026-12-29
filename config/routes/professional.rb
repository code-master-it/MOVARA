# frozen_string_literal: true

resources :professional_assignments, only: %i[create destroy]
resources :professional_invitations, only: [] do
  member do
    patch :accept
    patch :reject
    patch :cancel
  end
end
