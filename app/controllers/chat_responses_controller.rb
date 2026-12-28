# frozen_string_literal: true

class ChatResponsesController < ApplicationController
  include ActionController::Live

  before_action :authenticate_user!
  before_action :authorize_coach!

  def show
    user_prompt = params[:prompt].to_s.strip
    request_error = chat_request_error(user_prompt)
    return request_error if request_error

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
      ChatResponseService.new(**service_arguments(user_prompt)).call { |content| sse.write(message: content) }
    rescue ::ChatResponseApiError => e
      sse.write(message: api_error_message(e))
    ensure
      sse.close
    end
  end

  def api_error_message(error)
    if error.kind == :too_many_requests
      t('chat.errors.too_many_requests')
    else
      t('chat.errors.request_failed')
    end
  end

  def service_arguments(user_prompt)
    arguments = { user: current_user, prompt: user_prompt, objective: params[:objective] }
    arguments[:context_user] = coach_context_user if current_user.account_type_professional?
    arguments
  end

  def coach_context_user
    coach_context_users.find_by(id: params[:client_id].to_i) || raise(ActiveRecord::RecordNotFound)
  end

  def coach_context_users
    if current_user.valid_nutritionist?
      current_user.nutritionist_clients
    elsif current_user.valid_physical_educator?
      current_user.physical_educator_clients
    else
      User.none
    end
  end

  def professional_missing_client?
    current_user.account_type_professional? && params[:client_id].to_i.zero?
  end

  def professional_client_error
    return unless professional_missing_client?

    render json: { error: t('chat.errors.client_required') }, status: :unprocessable_content
  end

  def ensure_professional_client_assigned!
    return unless current_user.account_type_professional?

    client_id = params[:client_id].to_i
    raise ActiveRecord::RecordNotFound unless coach_context_users.exists?(id: client_id)
  end

  def chat_request_error(user_prompt)
    professional_client_error || ensure_professional_client_assigned! ||
      prompt_error(user_prompt) || rate_limit_error(user_prompt)
  end

  def prompt_error(user_prompt)
    guard = ChatAbuseGuard.new(user: current_user, prompt: user_prompt)
    status, message = guard.validate
    return if status.nil?

    render json: { error: message }, status: status
  end

  def rate_limit_error(user_prompt)
    guard = ChatAbuseGuard.new(user: current_user, prompt: user_prompt)
    return if guard.request_allowed?

    render json: { error: t('chat.errors.too_many_requests') }, status: :too_many_requests
  end
end
