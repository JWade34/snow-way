# Daily: the iPhone app's App Store numbers (impressions, page views, downloads, by source and campaign) into
# app_store_stats, for the admin Growth tab and the Monday email. The outcome shows on the Growth tab.
class AppStoreSyncJob < ApplicationJob
  queue_as :default

  STATUS_KEY = "app_store_sync_status".freeze

  def self.status = Rails.cache.read(STATUS_KEY)

  def perform
    return unless AppStoreConnect.configured?
    rows = AppStoreStat.store!(AppStoreConnect.new.daily_rows)
    message = rows.zero? ? "connected, waiting for Apple's first daily reports (usually 1 to 2 days)" : "#{rows} rows"
    Rails.cache.write(STATUS_KEY, { "at" => Time.current, "ok" => true, "message" => message })
  rescue StandardError => e
    Rails.logger.error "[AppStoreSync] failed: #{e.class}: #{e.message}"
    Rails.cache.write(STATUS_KEY, { "at" => Time.current, "ok" => false, "message" => "#{e.class}: #{e.message.truncate(600)}" })
  end
end
