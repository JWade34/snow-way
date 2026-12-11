# Daily: sends up to 100 pages to Bing's URL Submission API, the pages with the most Google impressions first,
# skipping any sent in the last 30 days. Bing had 669 of ~1,800 pages in its index on 12/9 and crawls 40 to 130 a
# day, so this works through the site in about 18 days. Copilot answers from Bing, and ChatGPT search partly does.
class BingSubmitJob < ApplicationJob
  queue_as :default
  DAILY_LIMIT = 100
  RESUBMIT_AFTER = 30.days
  SENT_KEY = "bing_submit:sent".freeze
  STATUS_KEY = "bing_submit:status".freeze

  def self.status = Rails.cache.read(STATUS_KEY)

  def perform
    return unless Rails.env.production? && BingWebmaster.configured?

    sent = Rails.cache.read(SENT_KEY) || {}
    urls = self.class.next_batch(sent)
    return if urls.empty?

    BingWebmaster.new.submit_urls(urls)
    today = Date.current.to_s
    Rails.cache.write(SENT_KEY, sent.merge(urls.index_with { today }))
    Rails.cache.write(STATUS_KEY, { "at" => Time.current, "ok" => true, "sent" => urls.size }, expires_in: 30.days)
  rescue StandardError => e
    Rails.cache.write(STATUS_KEY, { "at" => Time.current, "ok" => false, "error" => e.message.to_s.truncate(200) }, expires_in: 30.days)
    Rails.logger.error("[bing_submit] #{e.class}: #{e.message}")
  end

  # Every public URL, most Google impressions (last 28 days) first, minus those sent within RESUBMIT_AFTER.
  def self.next_batch(sent, limit: DAILY_LIMIT)
    cutoff = (Date.current - RESUBMIT_AFTER).to_s
    impressions = SearchStat.where(source: "google", query: "").where(date: 28.days.ago.to_date..)
      .group(:page).sum(:impressions)
    SitePages.all_paths.sort_by { |path| -impressions.fetch(path, 0) }
      .map { |path| SitePages.url(path) }
      .reject { |url| sent[url].to_s > cutoff }
      .first(limit)
  end
end
