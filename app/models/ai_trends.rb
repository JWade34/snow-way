# What's working in AI search, over time (admin/ai). Built from the weekly citation checks (AiCitationCheck) and
# AI assistant visits (AiReferral). Nothing here is estimated: every row is a recorded check or visit.
module AiTrends
  Event = Struct.new(:query, :engine, :on, :kind, :path, :changes, keyword_init: true) # kind: :gained or :lost
  PageTrend = Struct.new(:path, :this_week, :last_week, :cited_in, keyword_init: true) do
    def delta = this_week - last_week
  end
  CHANGE_LOOKBACK = 60.days

  module_function

  # Each time a question started or stopped citing us on an engine, newest first. Error runs are skipped, so a
  # failed API call never shows up as a loss.
  def citation_events(limit: 40)
    events = []
    AiCitationCheck.where(error: nil).order(:checked_on).group_by { |c| [ c.engine, c.query ] }.each do |(engine, query), checks|
      checks.each_cons(2) do |before, now|
        next if before.cited == now.cited
        path = path_of(Array((now.cited ? now : before).snowway_urls).first)
        events << Event.new(query: query, engine: engine, on: now.checked_on, kind: now.cited ? :gained : :lost, path: path,
                            changes: now.cited ? changes_before(path, now.checked_on) : [])
      end
    end
    events.sort_by { |e| [ -e.on.jd, e.query ] }.first(limit)
  end

  # Where each question stands now: cited on which engines, and since when.
  def standings
    latest = AiCitationCheck.latest_run.where(error: nil).to_a
    latest.group_by(&:query).map do |query, checks|
      cited = checks.select(&:cited).map(&:engine).sort
      since = cited.any? ? cited_since(query) : nil
      { query: query, cited: cited, of: checks.size, since: since }
    end.sort_by { |s| [ -s[:cited].size, s[:query] ] }
  end

  # AI assistant visits per page: the last 7 days against the 7 before, biggest movers first.
  def page_trends(today = Date.current, limit: 20)
    this_week = AiReferral.where(visited_on: (today - 6)..today).group(:path).sum(:visits)
    last_week = AiReferral.where(visited_on: (today - 13)..(today - 7)).group(:path).sum(:visits)
    cited = AiCitationCheck.latest_run.where(cited: true).flat_map { |c| Array(c.snowway_urls).map { |u| path_of(u) } }.compact.tally
    (this_week.keys | last_week.keys).map { |p| PageTrend.new(path: p, this_week: this_week[p].to_i, last_week: last_week[p].to_i, cited_in: cited[p].to_i) }
      .sort_by { |t| [ -t.delta.abs, -t.this_week ] }.first(limit)
  end

  # Site changes logged on a page in the 60 days before it started being cited.
  def changes_before(path, on)
    return [] unless path
    SiteChange.where(path: path, status: %w[live kept needs_review], applied_at: (on - CHANGE_LOOKBACK).beginning_of_day..on.end_of_day)
      .order(applied_at: :desc).limit(3).to_a
  end

  # The first run of the current streak where at least one engine cited us for this question.
  def cited_since(query)
    runs = AiCitationCheck.where(query: query, error: nil).group(:checked_on).pluck(:checked_on, Arel.sql("MAX(CASE WHEN cited THEN 1 ELSE 0 END)"))
    runs.sort_by(&:first).reverse.take_while { |_, any| any.to_i == 1 }.map(&:first).min
  end

  def path_of(url)
    return nil if url.blank?
    URI.parse(url.to_s).path.presence || "/"
  rescue URI::InvalidURIError
    nil
  end
end
