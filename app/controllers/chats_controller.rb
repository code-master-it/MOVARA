# frozen_string_literal: true

class ChatsController < ApplicationController
  before_action :authenticate_user!
  before_action :authorize_coach!

  PER_PAGE = 5

  def index
    assign_coach_clients
    assign_coach_context
    assign_pagination
    respond_to do |format|
      format.html
      format.json { render json: chat_json }
    end
  end

  private

  def authorize_coach!
    return if PremiumFeaturePolicy.new(current_user).coach?

    redirect_to plans_path, alert: I18n.t('premium.coach_required')
  end

  def apply_filter(messages)
    return messages if params[:after_id].blank?

    messages.where(ChatMessage.arel_table[:id].gt(params[:after_id]))
  end

  def pagination_data
    messages = apply_filter(context_chat_messages)
    total_pages = pagination_total(messages)
    page = pagination_page(total_pages)

    { page:, total_pages:, messages: paginate_messages(messages, page) }
  end

  def pagination_total(messages)
    [(messages.count.to_f / PER_PAGE).ceil, 1].max
  end

  def pagination_page(total_pages)
    (params[:page] || total_pages).to_i.clamp(1, total_pages)
  end

  def paginate_messages(messages, page)
    messages.offset((page - 1) * PER_PAGE).limit(PER_PAGE)
  end

  def assign_pagination
    page_data = pagination_data
    @total_pages = page_data[:total_pages]
    @page = page_data[:page]
    @messages = page_data[:messages]
    @serialized_chat_messages = serialized_messages(@messages)
  end

  def chat_json
    { messages_html: rendered_messages, pagination: { page: @page, total_pages: @total_pages } }
  end

  def rendered_messages
    return '' unless @serialized_chat_messages.any?

    render_to_string(partial: 'chats/message', collection: @serialized_chat_messages, as: :message, formats: [:html])
  end

  def serialized_messages(messages)
    messages.map do |msg|
      {
        id: msg.id,
        role: msg.role,
        content: msg.content,
        label: msg.role == 'assistant' ? t('chat.assistant_label') : t('chat.user_label'),
        date: ActionController::Base.helpers.time_ago_in_words(msg.created_at)
      }
    end
  end

  def assign_coach_clients
    @coach_clients = if current_user.valid_nutritionist?
                       current_user.nutritionist_clients.order(:name).to_a
                     elsif current_user.valid_physical_educator?
                       current_user.physical_educator_clients.order(:name).to_a
                     else
                       []
                     end
  end

  def assign_coach_context
    @coach_context_user = if current_user.account_type_professional?
                            resolve_professional_context
                          else
                            current_user
                          end
  end

  def resolve_professional_context
    return @coach_clients.first if params[:client_id].blank?

    client = @coach_clients.find { |candidate| candidate.id == params[:client_id].to_i }
    raise ActiveRecord::RecordNotFound unless client

    client
  end

  def context_chat_messages
    return ChatMessage.none unless @coach_context_user

    current_user.chat_messages.ordered.for_context(@coach_context_user)
  end
end
