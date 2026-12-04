# One day of a Google Play number for the Android app, from Play's monthly report files (GooglePlayReports).
# metric: visitors (store listing visitors), acquisitions (store listing acquisitions), installs (daily user
# installs), uninstalls. dimension "" is the day's total; "source:Google Play search" / "campaign:ikon" split it.
class PlayStoreStat < ApplicationRecord
  METRICS = %w[visitors acquisitions installs uninstalls].freeze

  scope :totals, -> { where(dimension: "") }

  def self.store!(rows)
    return 0 if rows.empty?
    now = Time.current
    upsert_all(rows.map { |r| r.merge(created_at: now, updated_at: now) }, unique_by: :index_play_store_stats_unique)
    rows.size
  end

  def self.sums(range) = totals.where(date: range).group(:metric).sum(:value)

  def self.breakdown(range, metric, kind, limit: 6)
    where(date: range, metric:).where("dimension LIKE ?", "#{kind}:%").group(:dimension).sum(:value)
      .map { |d, v| [ d.delete_prefix("#{kind}:"), v ] }.sort_by { -_2 }.first(limit)
  end

  def self.last_date = maximum(:date)
end
