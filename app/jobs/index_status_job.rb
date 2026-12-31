# Daily: asks Google about every page in the full sitemap (URL Inspection API, read only). Google allows 2,000 checks a
# day per property; we have about 1,050 pages. Stalest first, so a run cut short by a deploy picks up where it stopped.
class IndexStatusJob < ApplicationJob
  queue_as :default
  STATUS_KEY = "indexing:url_inspection"
  LIMIT = 1_500
  AT_ONCE = 6
  MAX_FAILED_ROUNDS = 3

  def perform(limit: LIMIT)
    return unless SearchConsole.configured?
    checked = failures = 0
    error = nil
    due_paths.first(limit).each_slice(AT_ONCE) do |paths|
      # Google takes about 6 seconds an answer, so ask for a few at once. Only this thread touches the database.
      answers = paths.map { |path| Thread.new { ask(path) } }.map(&:value)
      rows, errors = answers.partition { |a| a.is_a?(Hash) }
      IndexStatus.upsert_all(rows, unique_by: :path) if rows.any?
      checked += rows.size
      failures = rows.any? ? 0 : failures + 1
      next if errors.empty?
      error = "#{errors.last.class}: #{errors.last.message}".truncate(200)
      # Over quota or no access: trying the next pages won't help.
      break if failures >= MAX_FAILED_ROUNDS || errors.any? { |e| [ 401, 403, 429 ].include?(e.status_code) }
    end
    Rails.cache.write(STATUS_KEY, { at: Time.current, checked: checked, error: error }, expires_in: 30.days)
    Rails.logger.info("[index status] checked #{checked} pages#{", last error #{error}" if error}")
  end

  private

  def ask(path)
    { path: path, checked_at: Time.current, **SearchConsole.new.inspect_path(path) }
  rescue Google::Apis::Error => e
    e
  end

  def due_paths
    last = IndexStatus.pluck(:path, :checked_at).to_h
    GoogleCore.all_paths.reject { |p| last[p] && last[p] > 20.hours.ago }
      .sort_by { |p| [ last[p] || Time.at(0), GoogleCore.include?(p) ? 0 : 1 ] }
  end
end
