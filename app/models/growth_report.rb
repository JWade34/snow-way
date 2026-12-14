# The funnel SnowWay optimizes: search impressions → clicks (Google + Bing) → email signups → affiliate clicks.
# Powers the admin Growth tab, the Monday email, and (later) the improvement loops.
class GrowthReport
  PageRow = Struct.new(:path, :impressions, :clicks, :position, :prev_clicks, :prev_impressions, :signups, :affiliate_clicks, keyword_init: true) do
    def ctr = impressions.positive? ? (clicks * 100.0 / impressions).round(1) : 0.0
    def striking_distance? = position && position.between?(4, 15) && impressions >= 50 && ctr < 3
    def winner? = (position && position <= 3 && clicks >= 5) || (prev_clicks.to_i >= 5 && clicks > prev_clicks * 1.2)
    # Clicks down 30%+, or impressions down 30%+ on a page with real reach (the JM hub's Monday alert rule: impressions
    # fall before clicks do, so this flags a slide a week or two earlier).
    def decaying? = (prev_clicks.to_i >= 20 && clicks < prev_clicks * 0.7) || impressions_slipping?
    def impressions_slipping? = prev_impressions.to_i >= 500 && impressions < prev_impressions * 0.7
  end

  attr_reader :range, :prev_range

  def initialize(range)
    @range = range
    length = (range.last - range.first).to_i + 1
    @prev_range = (range.first - length)..(range.first - 1)
  end

  # Last complete Monday–Sunday week.
  def self.last_week(today = Date.current)
    sunday = today.beginning_of_week(:monday) - 1
    new((sunday - 6)..sunday)
  end

  def self.trailing(days, today = Date.current)
    new((today - days)..(today - 1))
  end

  def totals(r = range)
    stats = SearchStat.pages.between(r)
    time = r.first.beginning_of_day..r.last.end_of_day
    {
      google_impressions: stats.where(source: "google").sum(:impressions), google_clicks: stats.where(source: "google").sum(:clicks),
      bing_impressions: stats.where(source: "bing").sum(:impressions), bing_clicks: stats.where(source: "bing").sum(:clicks),
      signups: Subscriber.where(created_at: time).distinct.count(:email),
      affiliate_clicks: AffiliateClick.where(created_at: time).count
    }.tap { |t| t[:impressions] = t[:google_impressions] + t[:bing_impressions]; t[:clicks] = t[:google_clicks] + t[:bing_clicks] }
  end

  def previous_totals = totals(prev_range)

  def pages
    @pages ||= begin
      cur = page_stats(range)
      prev = page_stats(prev_range)
      time = range.first.beginning_of_day..range.last.end_of_day
      signups = Subscriber.where(created_at: time).where.not(page_path: nil).group(:page_path).count
      clicks = AffiliateClick.where(created_at: time).group(:page_path).count
      (cur.keys | prev.keys | signups.keys | clicks.keys).map do |path| # prev too: a page that fell out of search entirely
        s = cur[path] || {}
        PageRow.new(path: path, impressions: s[:impressions].to_i, clicks: s[:clicks].to_i, position: s[:position],
                    prev_clicks: prev.dig(path, :clicks).to_i, prev_impressions: prev.dig(path, :impressions).to_i, signups: signups[path].to_i, affiliate_clicks: clicks[path].to_i)
      end.sort_by { |p| [ -p.clicks, -p.impressions ] }
    end
  end

  # Searches people use where SnowWay shows up but ranks poorly: candidates for new or better pages.
  def query_gaps(limit: 25)
    SearchStat.queries.between(range).where(source: "google")
      .group(:query).having("SUM(impressions) >= 10")
      .pluck(:query, Arel.sql("SUM(impressions)"), Arel.sql("SUM(clicks)"), Arel.sql("SUM(position * impressions) / SUM(impressions)"))
      .select { |_, _, _, pos| pos.to_f > 10 }
      .sort_by { |_, impr, _, _| -impr }.first(limit)
      .map { |q, impr, clicks, pos| { query: q, impressions: impr, clicks: clicks, position: pos.to_f.round(1) } }
  end

  # Pages with real search traffic that convert below the site average: where a better signup box or a
  # better-placed affiliate link pays most. Rates are per 100 search clicks (Google + Bing), our visit proxy.
  CONVERSION_MIN_CLICKS = 15
  AFFILIATE_WEIGHT = 0.5 # an email signup is worth more than one affiliate click

  def conversion_targets(limit: 15)
    rows = pages.select { |p| p.clicks >= CONVERSION_MIN_CLICKS }
    clicks = pages.sum(&:clicks)
    return { site: nil, pages: [] } if clicks.zero? || rows.empty?

    # The site average counts every page. Signups mostly come from resort pages with a few search clicks each, so
    # averaging only the 15+ click pages (gear guides, where nobody signs up) made the benchmark 0.
    site_signup = pages.sum(&:signups) * 100.0 / clicks
    site_aff = pages.sum(&:affiliate_clicks) * 100.0 / clicks
    targets = rows.map do |p|
      signup = p.signups * 100.0 / p.clicks
      aff = p.affiliate_clicks * 100.0 / p.clicks
      missed_signups = [ site_signup - signup, 0 ].max * p.clicks / 100
      missed_aff = [ site_aff - aff, 0 ].max * p.clicks / 100
      { path: p.path, clicks: p.clicks, signups: p.signups, affiliate_clicks: p.affiliate_clicks,
        signups_per_100: signup.round(2), affiliate_per_100: aff.round(2),
        missed_signups: missed_signups.round(1), missed_affiliate_clicks: missed_aff.round(1),
        score: (missed_signups + missed_aff * AFFILIATE_WEIGHT).round(2) }
    end
    { site: { signups_per_100: site_signup.round(2), affiliate_per_100: site_aff.round(2), min_clicks: CONVERSION_MIN_CLICKS },
      pages: targets.select { |t| t[:score].positive? }.sort_by { |t| -t[:score] }.first(limit) }
  end

  # Affiliate clicks by box (data-placement on the page), for the weekly keep / cut / test step. Clicks before
  # 12/10/2026 have no placement and are left out. PostHog has the same event with views, for rates per 1,000 views.
  def self.affiliate_placements(now = Time.current)
    week, prev, month = (now - 7.days)..now, (now - 14.days)...(now - 7.days), (now - 28.days)..now
    scope = AffiliateClick.where.not(placement: nil)
    count = ->(range) { scope.where(created_at: range).group(:placement).count }
    w, pw, m = count.(week), count.(prev), count.(month)
    merchants = scope.where(created_at: month).group(:placement, :merchant).count
    pages = scope.where(created_at: month).group(:placement, :page_path).count
    m.keys.union(w.keys).sort_by { |k| -m[k].to_i }.map do |k|
      { placement: k, clicks_7d: w[k].to_i, clicks_prev_7d: pw[k].to_i, clicks_28d: m[k].to_i,
        merchants_28d: merchants.select { |(pl, _), _| pl == k }.to_h { |(_, mer), n| [ mer, n ] },
        top_pages_28d: pages.select { |(pl, _), _| pl == k }.sort_by { |_, n| -n }.first(5).map { |(_, path), n| { path: path, clicks: n } } }
    end
  end

  # Questions from the latest AI citation check where no engine cited SnowWay, with who they cited instead.
  # Google clicks for the searches we're built to win (12/13: impressions are padded by "alternatives to <brand>"
  # searches that never click). Last 7 synced days vs the 7 before, per page group.
  FOCUS_GROUPS = {
    "region_forecast" => ->(path) { path.start_with?("/ski-resorts/") },
    "resort_forecast" => ->(path) { path.match?(%r{\A/resorts/[^/]+\z}) },
    "resort_weather" => ->(path) { path.match?(%r{\A/resorts/[^/]+/weather\z}) },
    "near_me" => ->(path) { path.start_with?("/ski-resorts-near") },
    "city_snow" => ->(path) { path.end_with?("-snow-forecast") },
    "where_is_it_snowing" => ->(path) { path == "/where-is-it-snowing" || path == "/snow-forecast-map" }
  }.freeze

  def self.focus_clicks(through = SearchStat.where(source: "google").maximum(:date))
    return {} unless through
    windows = { "last_7" => (through - 6)..through, "prior_7" => (through - 13)..(through - 7) }
    sums = windows.transform_values do |range|
      SearchStat.pages.where(source: "google").between(range).group(:page).pluck(:page, Arel.sql("SUM(clicks)"), Arel.sql("SUM(impressions)"), Arel.sql("SUM(position * impressions)"))
    end
    groups = FOCUS_GROUPS.merge("all" => ->(_) { true })
    { through: through }.merge(groups.to_h do |name, match|
      [ name, windows.keys.to_h do |w|
        rows = sums[w].select { |page, *| match.call(page.to_s) }
        imps = rows.sum { |r| r[2].to_i }
        [ w, { clicks: rows.sum { |r| r[1].to_i }, impressions: imps, position: imps.zero? ? nil : (rows.sum { |r| r[3].to_f } / imps).round(1) } ]
      end ]
    end)
  end

  def self.citation_gaps
    AiCitationCheck.latest_run.where(error: nil).group_by(&:query).filter_map do |query, checks|
      next if checks.any?(&:cited)
      { query: query, engines: checks.map(&:engine).sort, mentioned: checks.any?(&:mentioned),
        cited_instead: AiCitationCheck.competitors(checks, limit: 5) }
    end
  end

  def top_queries(limit: 15)
    SearchStat.queries.between(range).group(:query)
      .pluck(:query, Arel.sql("SUM(impressions)"), Arel.sql("SUM(clicks)"))
      .sort_by { |_, impr, clicks| [ -clicks, -impr ] }.first(limit)
  end

  def weekly_series(weeks: 8)
    last = self.class.last_week.range.last
    (0...weeks).map { |i| ((last - 6 - (7 * i))..(last - (7 * i))) }.reverse.map { |r| [ r, totals(r) ] }
  end

  def last_synced_on = SearchStat.maximum(:date)

  # Weekly signup check: where signups happened (form page) and where those visitors first landed, plus the pages
  # with the most search clicks and no signups (the first places to add or move an email box).
  def signups_by_page(limit: 8)
    time = range.first.beginning_of_day..range.last.end_of_day
    subs = Subscriber.where(created_at: time)
    rate = pages.sum(&:clicks).positive? ? (pages.sum(&:signups) * 100.0 / pages.sum(&:clicks)).round(2) : 0.0
    { total: subs.distinct.count(:email), per_100_clicks: rate,
      by_page: subs.group(Arel.sql("COALESCE(page_path, '(no page: app or email)')")).count.sort_by { |_, n| -n }.first(limit).to_h,
      by_landing: subs.where.not(landing_path: [ nil, "" ]).group(:landing_path).count.sort_by { |_, n| -n }.first(limit).to_h,
      by_platform: subs.group(Arel.sql("COALESCE(platform, 'unknown')")).count,
      no_signups: pages.select { |p| p.signups.zero? && p.clicks.positive? }.sort_by { |p| -p.clicks }.first(5).map { |p| [ p.path, p.clicks ] }.to_h }
  end

  # The season scoreboard (docs/marketing/2026-12-growth-plan.md): sharing, crews, partners and money, this week vs last.
  def scoreboard(r = range)
    time = r.first.beginning_of_day..r.last.end_of_day
    { share_visits: DailyTally.total("share_visit", r), share_visits_by_card: DailyTally.by_key("share_visit", r),
      share_clicks: DailyTally.total("share_click", r), share_clicks_by_place: DailyTally.by_key("share_click", r),
      share_signups: Subscriber.where(created_at: time, utm_source: "share").distinct.count(:email),
      new_crews: Crew.where(created_at: time).count, crew_joins_from_links: CrewMember.where(created_at: time).where.not(invited_by_id: nil).count,
      forecaster_clicks: DailyTally.by_key("forecaster_click", r),
      founding_members: FoundingMember.where(paid_at: time).count }
  end

  # Everyone we can reach, for the growth lead's 1,000-by-12/31 goal (docs/marketing/goals.yml). Groups overlap
  # (one person can be a subscriber, a crew member and an app user), so the parts are listed and the sum is a ceiling.
  def self.audience(now = Time.current)
    week = (now - 7.days)..now
    emails = Subscriber.where(unsubscribed_at: nil).distinct.pluck(:email) | CrewMember.emailable.distinct.pluck(:email)
    devices = PushSubscription.group(:platform).distinct.count(:endpoint)
    parts = {
      email_subscribers: Subscriber.where(unsubscribed_at: nil).distinct.count(:email),
      email_reachable: emails.size, # subscribers plus crew members who gave an email
      crews: Crew.count, crew_members: CrewMember.count,
      app_first_downloads: AppStoreStat.totals.where(metric: "first_downloads").sum(:value),
      app_push_devices: devices.slice("ios", "android").values.sum, web_push_devices: devices.fetch("web", 0),
      founding_members: FoundingMember.count
    }
    { **parts, reach_ceiling: parts.values_at(:email_reachable, :crew_members, :app_first_downloads).sum,
      last_7_days: { email_subscribers: Subscriber.where(created_at: week).distinct.count(:email),
                     crews: Crew.where(created_at: week).count, crew_members: CrewMember.where(created_at: week).count,
                     app_first_downloads: AppStoreStat.totals.where(metric: "first_downloads", date: week.first.to_date..now.to_date).sum(:value) },
      app_store_data_through: AppStoreStat.last_date }
  end

  private

  # Google + Bing page-level totals per path with impression-weighted position (Google only; Bing positions are coarser).
  def page_stats(r)
    SearchStat.pages.between(r).group(:page)
      .pluck(:page, Arel.sql("SUM(impressions)"), Arel.sql("SUM(clicks)"),
             Arel.sql("SUM(CASE WHEN source = 'google' THEN position * impressions END) / NULLIF(SUM(CASE WHEN source = 'google' THEN impressions END), 0)"))
      .to_h { |page, impr, clicks, pos| [ page, { impressions: impr.to_i, clicks: clicks.to_i, position: pos&.to_f&.round(1) } ] }
  end
end
