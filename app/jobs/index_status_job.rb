# Daily: asks Google about every page in the full sitemap (URL Inspection API, read only). Google allows 2,000 checks a
# day per property; we have about 1,050 pages. Stalest first, so a run cut short by a deploy picks up where it stopped.
class IndexStatusJob < ApplicationJob
  queue_as :default
  STATUS_KEY = "indexing:url_inspection"
  LIMIT = 1_500
  MAX_FAILURES_IN_A_ROW = 5

  def perform(limit: LIMIT)
    return unless SearchConsole.configured?
    console = SearchConsole.new
    checked = failures = 0
    error = nil
    due_paths.first(limit).each do |path|
      IndexStatus.upsert({ path: path, checked_at: Time.current, **console.inspect_path(path) }, unique_by: :path)
      checked += 1
      failures = 0
    rescue Google::Apis::Error => e
      error = "#{e.class}: #{e.message}".truncate(200)
      failures += 1
      # Over quota or no access: trying the next page won't help.
      break if failures >= MAX_FAILURES_IN_A_ROW || [ 401, 403, 429 ].include?(e.status_code)
    end
    Rails.cache.write(STATUS_KEY, { at: Time.current, checked: checked, error: error }, expires_in: 30.days)
    Rails.logger.info("[index status] checked #{checked} pages#{", last error #{error}" if error}")
  end

  private

  def due_paths
    last = IndexStatus.pluck(:path, :checked_at).to_h
    GoogleCore.all_paths.reject { |p| last[p] && last[p] > 20.hours.ago }
      .sort_by { |p| [ last[p] || Time.at(0), GoogleCore.include?(p) ? 0 : 1 ] }
  end
end
