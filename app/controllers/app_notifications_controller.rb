# The phone app's notification inbox. The device's push token is its key (posted, never in a URL).
#   POST /app_notifications        { endpoint }            -> { unseen: 2, items: [...] }  (last 14 days)
#   POST /app_notifications/seen   { endpoint, ids: [] }   -> marks those seen (no ids: all of them)
class AppNotificationsController < ApplicationController
  rate_limit to: 120, within: 1.hour, with: -> { head :too_many_requests }

  def index
    items = scope.recent.limit(20).to_a
    render json: { unseen: items.count { |n| n.seen_at.nil? }, items: }
  end

  def seen
    list = scope.unseen
    list = list.where(id: Array(params[:ids]).map(&:to_i)) if params[:ids].present?
    list.update_all(seen_at: Time.current)
    head :no_content
  end

  private

  def scope
    endpoint = params[:endpoint].to_s
    endpoint.match?(/\A[\w:-]{20,400}\z/) ? AppNotification.where(endpoint:) : AppNotification.none
  end
end
