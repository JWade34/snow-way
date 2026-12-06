# One growth push and its numbers since launch (db/growth_initiatives.yml). Search pushes: impressions, clicks, signups,
# affiliate clicks and AI-assistant visits on their pages, plus how many of the pages Google or Bing has shown at all
# (a stand-in for "indexed"). Link pushes: quality linking sites now vs the launch-day baseline.
class GrowthInitiative
  FILE = Rails.root.join("db/growth_initiatives.yml")
  attr_reader :key, :name, :launched_on, :goal, :paths, :baseline

  def self.all
    YAML.load_file(FILE).map { |h| new(h) }
  end

  def initialize(h)
    @key, @name, @goal = h["key"], h["name"], h["goal"]
    @launched_on = Date.parse(h["launched_on"])
    @paths = Array(h["paths"])
    @baseline = h["baseline"]
  end

  def stats(today = Date.current)
    goal == "links" ? link_stats : search_stats(launched_on..(today - 1)).merge(last_7_days: search_stats((today - 7)..(today - 1)).except(:pages_in_search))
  end

  private

  def search_stats(r)
    time = r.first.beginning_of_day..r.last.end_of_day
    rows = SearchStat.pages.between(r).where(page: paths).group(:page).pluck(:page, Arel.sql("SUM(impressions)"), Arel.sql("SUM(clicks)"))
    { days_live: (r.last - launched_on).to_i + 1, impressions: rows.sum { |_, i, _| i.to_i }, clicks: rows.sum { |_, _, c| c.to_i },
      pages_in_search: "#{rows.count { |_, i, _| i.to_i.positive? }} of #{paths.size}",
      signups: Subscriber.where(created_at: time, page_path: paths).distinct.count(:email),
      affiliate_clicks: AffiliateClick.where(created_at: time, page_path: paths).count,
      ai_visits: AiReferral.where(visited_on: r, path: paths).sum(:visits) }
  end

  def link_stats
    now = BacklinkSnapshot.latest
    return { baseline: baseline, quality_domains: nil, note: "no backlink snapshot yet (Sundays 8pm)" } unless now
    { baseline: baseline, quality_domains: now.quality_domains, change: now.quality_domains - baseline.to_i,
      all_domains: now.referring_domains, checked_on: now.checked_on, new_this_week: now.new_domains.map { |d| d["domain"] } }
  end
end
