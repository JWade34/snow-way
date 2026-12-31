# Daily: resubmits the sitemap to Google through the Search Console API (Bing gets new and changed pages through
# IndexNowJob on every deploy and forecast refresh). The result shows on /admin/growth under "Indexing".
class SitemapSubmitJob < ApplicationJob
  queue_as :default
  STATUS_KEY = "indexing:google_sitemap"
  REMOVED_STATUS_KEY = "indexing:google_removed_sitemap"

  BING_STATUS_KEY = "indexing:bing_sitemap"

  def perform
    return unless Rails.env.production?
    submit_bing_feed if BingWebmaster.configured?
    return unless SearchConsole.configured?
    SearchConsole.submit_sitemap
    Rails.cache.write(STATUS_KEY, { at: Time.current, ok: true }, expires_in: 30.days)
    submit_removed
  rescue StandardError => e
    Rails.cache.write(STATUS_KEY, { at: Time.current, ok: false, error: e.message.to_s.truncate(200) }, expires_in: 30.days)
    Rails.logger.error("[sitemap] Google sitemap submit failed: #{e.class}: #{e.message}")
  end

  private

  # The temporary list of hidden pages (SitemapsController#removed). Taken out of Search Console once Google has re-read them all.
  def submit_removed
    pending = IndexStatus.pending_removal.size
    pending.positive? ? SearchConsole.submit_sitemap(SearchConsole::REMOVED_SITEMAP) : SearchConsole.delete_sitemap(SearchConsole::REMOVED_SITEMAP)
    Rails.cache.write(REMOVED_STATUS_KEY, { at: Time.current, ok: true, pending: pending }, expires_in: 30.days)
  rescue StandardError => e
    Rails.cache.write(REMOVED_STATUS_KEY, { at: Time.current, ok: false, error: e.message.to_s.truncate(200) }, expires_in: 30.days)
    Rails.logger.error("[sitemap] Google removal list failed: #{e.class}: #{e.message}")
  end

  # Bing gets the full sitemap: Google sees only the core pages (GoogleCore), Bing and the AI engines see them all.
  def submit_bing_feed
    BingWebmaster.new.submit_feed("https://snowway.app/sitemap-all.xml")
    Rails.cache.write(BING_STATUS_KEY, { at: Time.current, ok: true }, expires_in: 30.days)
  rescue StandardError => e
    Rails.cache.write(BING_STATUS_KEY, { at: Time.current, ok: false, error: e.message.to_s.truncate(200) }, expires_in: 30.days)
    Rails.logger.error("[sitemap] Bing sitemap submit failed: #{e.class}: #{e.message}")
  end
end
