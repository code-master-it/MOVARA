# frozen_string_literal: true

Rails.application.routes.draw do
  resources :weights, only: %i[index new create]
  resources :meals
  root to: 'dashboard#index'
  resources :workouts
  resources :workout_plans do
    resources :sessions, controller: 'workout_plan_sessions', only: %i[show edit update]
  end
  resources :diets
  resources :meal_diaries
  resources :fatsecret_foods, only: %i[index show]
  devise_for :users, controllers: { registrations: 'registrations' }
  resources :chats, only: [:index]
  resource :chat_responses, only: [:show]
  get '/plans', to: 'plans#index', as: :plans
  get '/training_zones', to: 'training_zones#index', as: :training_zones
  patch '/training_zones', to: 'training_zones#update', as: :update_training_zones
  get 'unit_conversions/convert', to: 'unit_conversions#convert'

  draw :notifications
  draw :strava

  resources :professional_assignments, only: %i[create destroy]
  resources :professional_invitations, only: [] do
    member do
      patch :accept
      patch :reject
      patch :cancel
    end
  end

  match '*path', to: 'errors#not_found', via: :all
end
