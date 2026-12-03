# One day of an App Store number for the iPhone app, from Apple's Analytics Reports (App Store Connect API).
# metric: impressions, page_views, first_downloads, redownloads. dimension "" is the day's total;
# "source:App Store search" / "campaign:ikon" split the same number by where it came from.
class AppStoreStat < ApplicationRecord
  METRICS = %w[impressions page_views first_downloads redownloads].freeze

  scope :totals, -> { where(dimension: "") }

  def self.store!(rows)
    return 0 if rows.empty?
    now = Time.current
    upsert_all(rows.map { |r| r.merge(created_at: now, updated_at: now) }, unique_by: :index_app_store_stats_unique)
    rows.size
  end

  # { "impressions" => 120, ... } summed over the date range.
  def self.sums(range) = totals.where(date: range).group(:metric).sum(:value)

  # [["App Store search", 12], ...] for one metric, biggest first.
  def self.breakdown(range, metric, kind, limit: 6)
    where(date: range, metric:).where("dimension LIKE ?", "#{kind}:%").group(:dimension).sum(:value)
      .map { |d, v| [ d.delete_prefix("#{kind}:"), v ] }.sort_by { -_2 }.first(limit)
  end

  def self.last_date = maximum(:date)
end
