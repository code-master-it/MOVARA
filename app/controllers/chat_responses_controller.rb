# frozen_string_literal: true

class ChatResponsesController < ApplicationController
  include ActionController::Live

  before_action :authenticate_user!
  before_action :authorize_coach!

  def show
    return head :unprocessable_content if professional_without_valid_client?

    user_prompt = params[:prompt].to_s.strip
    guard = ChatAbuseGuard.new(user: current_user, prompt: user_prompt)
    validation_status, validation_message = guard.validate
    return render json: { error: validation_message }, status: validation_status unless validation_status.nil?
    return head :too_many_requests unless guard.request_allowed?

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
    ensure
      sse.close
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

  def professional_without_valid_client?
    return false unless current_user.account_type_professional?

    client_id = params[:client_id].to_i
    client_id.zero? || !coach_context_users.exists?(id: client_id)
  end
end
