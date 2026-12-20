# Every public, indexable URL. One list feeds the sitemap, /llms.txt, and IndexNow.
module SitePages
  BASE = "https://snowway.app".freeze
  # Lift-ticket, where-to-stay and best-time templates were rewritten on this day (commit e97e623). Sitemap lastmod.
  RESORT_SUBPAGES_CHANGED_ON = Date.new(2026, 12, 18)

  module_function

  def static_paths
    %w[/ /resorts /where-is-it-snowing /snow-forecast-map /ski-forecast-this-weekend /colorado-ski-forecast-this-weekend /utah-ski-forecast-this-weekend /lake-tahoe-ski-forecast-this-weekend /new-england-ski-forecast-this-weekend /pacific-northwest-ski-forecast-this-weekend /snow-totals /colorado-snow-totals /utah-snow-totals /lake-tahoe-snow-totals /pacific-northwest-snow-totals /new-england /ski-resorts /ikon-vs-epic /best-ski-apps /snowway-vs-opensnow /snowway-vs-onthesnow /ski-resort-opening-dates /best-ski-resorts-for-christmas /white-christmas-odds /mlk-weekend-skiing /presidents-day-weekend-skiing /ski-resorts-open-now /esquiar-desde-mexico /ski-pass-blackout-dates /epic-day-pass /when-do-ski-pass-prices-go-up /guides /widget /app /plus /weather
       /snowboard-size-chart /ski-size-chart /ski-boot-size-chart /mountain-bike-tire-pressure /mountain-bike-size-chart /about /sponsor /authors/justin-mckelvey /affiliate-disclosure /privacy
       /epic-pass-resorts /ikon-pass-resorts /indy-pass-resorts /mountain-collective-resorts /epic-pass-price /ikon-pass-price /indy-pass /mountain-collective-pass /powder-report /powder-calendar /ski-trip-planner /ski-resorts-near-me /compare /snowiest-ski-resorts /ski-resort-snowpack /getting-there /powder-day-odds /black-friday-ski-deals]
  end

  # 2026-12-15 (Justin OK): Google cut the whole site ~90% on 12/12, likely the 12/8-9 spam update after ~500 template
  # pages. Pages that earned ~0 Google clicks in the 28 days before stay live for people, the app and links, but carry
  # noindex and are left out of this list (so out of the sitemap, IndexNow and Bing submit): /resorts/*/weather (365
  # pages, 4 clicks), /resorts/*/webcams and /trail-map (6 clicks), 54 of 64 /<place>-snow-forecast pages and the
  # /city-snow-forecasts hub (0), 23 of 25 things-to-do pages (1). SnowPlace#search?, WinterTown#search?.
  # docs/growth/prune-proposal-2026-12-15.md
  def resort_paths(resorts = Resort.order(:name))
    resorts.flat_map { |r| [ "/resorts/#{r.slug}", ("/resorts/#{r.slug}/best-time-to-ski" if r.best_time_in_search?) ].compact } + lodging_paths(resorts)
  end

  def lodging_paths(resorts = Resort.order(:name))
    resorts.select { |r| Lodging.slugs.include?(r.slug) }.map { |r| "/resorts/#{r.slug}/where-to-stay" } +
      resorts.select { |r| LiftTickets.slugs.include?(r.slug) }.map { |r| "/resorts/#{r.slug}/lift-tickets" }
  end

  def comparison_paths
    Comparison.all.map { |c| "/compare/#{c.slug}" }
  end

  def month_paths
    SkiMonth.all.map { |m| "/best-places-to-ski-in-#{m.slug}" } + StateBestTime.all.map { |s| "/best-time-to-ski-in-#{s.slug}" } + SnowTiming.all.map(&:path) + [ NewEnglandSnowfall::PATH ]
  end

  def travel_paths
    TravelList.paths + WinterTown.all.select(&:search?).map(&:path) + BestResorts.all.map(&:path)
  end

  def trip_route_paths
    RoutePage.all.map { |p| "/getting-there/#{p.slug}" }
  end

  def region_paths
    (Region.all + Region.groups).map { |r| "/ski-resorts/#{r.slug}" }
  end

  def hub_paths
    SkiHub.all.map { |h| "/ski-resorts-near/#{h.slug}" }
  end

  def guide_paths
    GuideTopic.all.map { |t| "/guides/#{t.slug}" } + Guide.all.map { |g| "/guides/#{g.slug}" }
  end

  def report_paths
    PowderReport.order(:week_of).map { |r| "/powder-report/#{r.week_of.iso8601}" }
  end

  # Pages that only exist once Justin publishes something from the admin area.
  def optional_paths
    GearItem.visible.exists? ? [ "/what-i-ride" ] : []
  end

  def night_skiing_paths
    return [] if NightSkiing.slugs.empty?
    [ "/night-skiing" ] + NightSkiing.states.keys.map { |s| "/night-skiing-in-#{NightSkiing.state_slug(s)}" }
  end

  def snowmobile_paths
    return [] if SnowmobileTown.all.empty?
    # 2026-12-20 (Justin OK): town pages earned 0 Google impressions in the 28 days before the 12/12 drop. They stay live for
    # people and links but leave search; the hub (6 clicks) stays. docs/growth/prune-proposal-2026-12-15.md, 12/20 update
    [ "/snowmobile-rentals" ]
  end

  def closest_paths
    ClosestResorts.all.select(&:nearest).reject(&:hub_slug).map(&:path)
  end

  def bike_park_paths
    return [] if BikePark.all.empty?
    # 2026-12-20 (Justin OK): 0 Google clicks before the 12/12 drop and out of season. Park, state and near-me pages stay live
    # but leave search until the spring bike push; only the /bike-parks hub stays. Prune proposal, 12/20 update
    [ "/bike-parks" ]
  end

  def all_paths
    static_paths + ChristmasTown.all.map(&:path) + [ "/mountain-pass-weather" ] + SnowPlace.searchable.map(&:path) + Highway.all.map(&:path) + optional_paths + night_skiing_paths + snowmobile_paths + closest_paths + bike_park_paths + resort_paths + comparison_paths + month_paths + travel_paths + trip_route_paths + region_paths + hub_paths + guide_paths + report_paths
  end

  def url(path)
    "#{BASE}#{path == "/" ? "/" : path}"
  end

  # Pages whose content changes with each forecast refresh.
  SNOWY_INCHES = 3 # resorts with this much snow in the next 7 days get resubmitted every day

  # Daily IndexNow list: the hub pages, plus resort pages with real snow coming (their forecast is news). Every resort
  # page goes on Mondays. Resubmitting ~1,000 barely changed pages every night wasted Bing's crawl on them
  # (Bing flagged "limited crawl capacity" on 11/29), so new pages and storms got crawled later.
  def forecast_urls(date = Date.current)
    resorts = Resort.order(:name)
    resorts = resorts.where(id: Resort.projected_totals(date).select { |_, v| v >= SNOWY_INCHES }.keys) unless date.monday?
    (FORECAST_PATHS + resorts.map { |r| "/resorts/#{r.slug}" } + region_paths + hub_paths).map { |p| url(p) }
  end

  FORECAST_PATHS = %w[/ /resorts /where-is-it-snowing /ski-forecast-this-weekend /colorado-ski-forecast-this-weekend /utah-ski-forecast-this-weekend /lake-tahoe-ski-forecast-this-weekend /new-england-ski-forecast-this-weekend /pacific-northwest-ski-forecast-this-weekend /snow-totals /colorado-snow-totals /utah-snow-totals /lake-tahoe-snow-totals /pacific-northwest-snow-totals /new-england /powder-report /ski-resort-snowpack /ski-resorts /ikon-vs-epic /epic-pass-resorts /ikon-pass-resorts /indy-pass-resorts].freeze

  # Sitemap lastmod (2026-12-15): only pages whose main content is the daily forecast get today's date. Every URL said
  # "today" every day, which teaches Google to ignore our lastmod. Pages without a real change date leave it out.
  def fresh_paths
    @fresh_paths = nil if Rails.env.development?
    @fresh_paths ||= (FORECAST_PATHS + region_paths + hub_paths + SnowPlace.searchable.map(&:path) + Highway.all.map(&:path) + [ "/mountain-pass-weather", "/snow-forecast-map" ]).to_set
  end
end
