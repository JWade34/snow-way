# Daily: the Android app's Google Play numbers (store listing visitors, acquisitions by source, installs,
# uninstalls) into play_store_stats, for the admin Growth tab and the Monday email. The outcome shows on the Growth tab.
class PlayStoreSyncJob < ApplicationJob
  queue_as :default

  STATUS_KEY = "play_store_sync_status".freeze

  def self.status = Rails.cache.read(STATUS_KEY)

  def perform
    return unless GooglePlayReports.configured?
    rows = PlayStoreStat.store!(GooglePlayReports.new.daily_rows)
    message = rows.zero? ? "connected, waiting for Play's first report files (usually 3 to 7 days after launch)" : "#{rows} rows"
    Rails.cache.write(STATUS_KEY, { "at" => Time.current, "ok" => true, "message" => message })
  rescue StandardError => e
    Rails.logger.error "[PlayStoreSync] failed: #{e.class}: #{e.message}"
    Rails.cache.write(STATUS_KEY, { "at" => Time.current, "ok" => false, "message" => "#{e.class}: #{e.message.truncate(600)}" })
  end
end
