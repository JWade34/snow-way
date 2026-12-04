# Daily: resubmits the sitemap to Google through the Search Console API (Bing gets new and changed pages through
# IndexNowJob on every deploy and forecast refresh). The result shows on /admin/growth under "Indexing".
class SitemapSubmitJob < ApplicationJob
  queue_as :default
  STATUS_KEY = "indexing:google_sitemap"

  def perform
    return unless Rails.env.production? && SearchConsole.configured?
    SearchConsole.submit_sitemap
    Rails.cache.write(STATUS_KEY, { at: Time.current, ok: true }, expires_in: 30.days)
  rescue StandardError => e
    Rails.cache.write(STATUS_KEY, { at: Time.current, ok: false, error: e.message.to_s.truncate(200) }, expires_in: 30.days)
    Rails.logger.error("[sitemap] Google sitemap submit failed: #{e.class}: #{e.message}")
  end
end
