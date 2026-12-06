# frozen_string_literal: true

class ChatResponsesController < ApplicationController
  include ActionController::Live

  before_action :authenticate_user!
  before_action :authorize_coach!

  def show
    user_prompt = params[:prompt].to_s.strip
    guard = ChatAbuseGuard.new(user: current_user, prompt: user_prompt)
    validation_status, validation_message = guard.validate
    return render json: { error: validation_message }, status: validation_status unless validation_status.nil?
    return head :too_many_requests unless guard.allow_request!

    configure_stream_headers
    stream_response(user_prompt)
  end

  private

  def authorize_coach!
    return if PremiumFeaturePolicy.new(current_user).coach?

    redirect_to plans_path, alert: I18n.t('premium.coach_required')
  end

  def configure_stream_headers
    response.headers['Content-type'] = 'text/event-stream'
    response.headers['Last-Modified'] = Time.now.httpdate
  end

  def stream_response(user_prompt)
    sse = SSE.new(response.stream, event: 'message')
    begin
      ChatResponseService.new(
        user: current_user,
        prompt: user_prompt,
        objective: params[:objective]
      ).call do |content|
        sse.write(message: content)
      end
    ensure
      sse.close
    end
  end
end
