# frozen_string_literal: true

class NotificationsController < ApplicationController
  before_action :authenticate_user!

  def index
    StreakNotificationService.new(current_user).call
    @notifications = current_user.notifications.recent.limit(20)
  end

  def mark_read
    notification = current_user.notifications.find(params[:id])
    notification.mark_read!
    redirect_to notifications_path
  end

  def mark_all_read
    current_user.notifications.unread.find_each(&:mark_read!)
    redirect_to notifications_path
  end
end
