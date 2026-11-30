# frozen_string_literal: true

get '/notifications', to: 'notifications#index', as: :notifications
patch '/notifications/mark_all_read', to: 'notifications#mark_all_read', as: :mark_all_read_notifications
patch '/notifications/:id/mark_read', to: 'notifications#mark_read', as: :mark_read_notification
