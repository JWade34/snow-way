# A notification the phone apps received (powder, crew, deal, weekly, welcome). The app's Alerts tab lists recent
# ones and the "new alert" banner shows the latest unseen one, so a red badge on the icon is never a mystery.
# endpoint is the device's push token, the same one PushSubscription keeps. Nothing personal is stored.
class AppNotification < ApplicationRecord
  KEEP = 30.days
  RECENT = 14.days

  scope :recent, -> { where(created_at: RECENT.ago..).order(created_at: :desc) }
  scope :unseen, -> { where(seen_at: nil) }

  def self.record(endpoint:, title:, body:, url:, tag:)
    create!(endpoint:, title: title.to_s.truncate(200), body: body.to_s.truncate(400).presence, url: in_app_path(url), tag:)
    where(endpoint:, created_at: ...KEEP.ago).delete_all
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.warn("[app_notification] #{e.class}") # never block a push over the log
  end

  # Links stay inside the app: keep the path and query of snowway.app links, drop anything else.
  def self.in_app_path(url)
    uri = URI.parse(url.to_s)
    return nil unless uri.host.nil? || uri.host.end_with?("snowway.app")
    [ uri.path.presence || "/", uri.query ].compact.join("?")
  rescue URI::InvalidURIError
    nil
  end

  def as_json(*) = { id:, title:, body:, url:, at: created_at.iso8601, seen: seen_at.present? }
end
