# frozen_string_literal: true

get '/strava/connect', to: 'strava#connect', as: :strava_connect
get '/strava/callback', to: 'strava#callback', as: :strava_callback
post '/strava/sync', to: 'strava#sync', as: :strava_sync
get '/strava/status', to: 'strava#status', as: :strava_status
delete '/strava/disconnect', to: 'strava#disconnect', as: :strava_disconnect
