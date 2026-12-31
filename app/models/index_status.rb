# Google's own answer for one page: is it indexed, and when did Googlebot last read it (IndexStatusJob, daily).
# docs/growth/google-recovery-2026-12.md: the cleanup only counts once Google has re-read a page.
class IndexStatus < ApplicationRecord
  # The cleanup shipped 12/22; a crawl from 12/23 on has certainly seen it.
  CLEANUP_SEEN_FROM = Time.utc(2026, 12, 23)
  UNKNOWN = "URL is unknown to Google".freeze

  scope :seen_cleanup, -> { where(last_crawled_at: CLEANUP_SEEN_FROM..) }

  def indexed? = verdict == "PASS"
  def seen_cleanup? = last_crawled_at.present? && last_crawled_at >= CLEANUP_SEEN_FROM

  # Hidden pages Google still has an old copy of. Pages it re-read, or never knew, need no removal request.
  def self.pending_removal(hidden = GoogleCore.hidden_paths)
    done = seen_cleanup.or(where(coverage_state: UNKNOWN)).pluck(:path).to_set
    hidden.reject { |path| done.include?(path) }
  end

  # The recovery numbers for loop.json, read every morning by bin/google-recovery.
  def self.summary
    core, hidden = all.to_a.partition { |s| GoogleCore.include?(s.path) }
    fresh, old = core.partition(&:seen_cleanup?)
    refused = fresh.reject(&:indexed?)
    { oldest_check: minimum(:checked_at), newest_check: maximum(:checked_at), last_run: Rails.cache.read(IndexStatusJob::STATUS_KEY),
      core: { checked: core.size, indexed: core.count(&:indexed?), reread_since_cleanup: fresh.size,
              reread_and_indexed: fresh.count(&:indexed?), reread_and_refused: refused.size, coverage: core.map(&:coverage_state).tally },
      hidden: { checked: hidden.size, still_indexed: hidden.count(&:indexed?), reread_since_cleanup: hidden.count(&:seen_cleanup?),
                coverage: hidden.map(&:coverage_state).tally },
      core_reread_and_indexed: listing(fresh.select(&:indexed?)), core_reread_and_refused: listing(refused),
      core_waiting_for_google: listing(old) }
  end

  def self.listing(rows)
    rows.sort_by { |s| s.last_crawled_at || Time.at(0) }.reverse.map { |s| { path: s.path, last_crawled: s.last_crawled_at&.to_date, state: s.coverage_state } }
  end
  private_class_method :listing
end
