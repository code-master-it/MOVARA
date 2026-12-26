# frozen_string_literal: true

class NotificationsController < ApplicationController
  before_action :authenticate_user!

  def index
    if current_user.account_type_professional?
      @notifications = Notification.none
    else
      StreakNotificationService.new(current_user).call
      @notifications = current_user.notifications.recent.limit(20)
    end
    @pending_invitations = current_user.professional_invitations.pending
                                       .includes(:nutritionist, :physical_educator)
                                       .order(created_at: :desc)
  end

  def mark_read
    notification = current_user.notifications.find(params[:id]) unless current_user.account_type_professional?
    notification&.mark_read!
    redirect_to notifications_path
  end

  def mark_all_read
    current_user.notifications.unread.find_each(&:mark_read!) unless current_user.account_type_professional?
    redirect_to notifications_path
  end
end
