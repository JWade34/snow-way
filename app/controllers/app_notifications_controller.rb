# The phone app's notification inbox. The device's push token is its key (posted, never in a URL).
#   POST /app_notifications        { endpoint }            -> { unseen: 2, items: [...] }  (last 14 days)
#   POST /app_notifications/seen   { endpoint, ids: [] }   -> marks those seen (no ids: all of them)
#   POST /app_notifications/clear  { endpoint, ids: [] }   -> removes those from the list (no ids: all of them)
class AppNotificationsController < ApplicationController
  # The native Alerts tab (2.0) reads the inbox directly. Browsers can't add this header cross-site without a CORS
  # preflight this app never allows, so it's safe proof the request isn't a forgery (same rule as push_subscriptions).
  skip_forgery_protection if: -> { request.headers["X-SnowWay-Native"] == "1" }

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

  def clear
    list = scope
    list = list.where(id: Array(params[:ids]).map(&:to_i)) if params[:ids].present?
    list.delete_all
    head :no_content
  end

  private

  def scope
    endpoint = params[:endpoint].to_s
    endpoint.match?(/\A[\w:-]{20,400}\z/) ? AppNotification.where(endpoint:) : AppNotification.none
  end
end
