class Resort < ApplicationRecord
  DATA_FILE = Rails.root.join("db/resorts.yml")
  FACTS_FILE = Rails.root.join("db/resort_facts.yml")
  PASS_LABELS = {
    "epic" => "Epic Pass", "ikon" => "Ikon Pass", "both" => "Epic & Ikon",
    "independent" => "Independent"
  }.freeze

  # Next `days` days, today included.
  def self.forecast_window(as_of = Date.current, days: 7)
    as_of..(as_of + days - 1)
  end

  AIRPORTS = {
    "ABQ" => "Albuquerque International Sunport", "ALB" => "Albany International",
    "ANC" => "Ted Stevens Anchorage International", "ASE" => "Aspen/Pitkin County",
    "BLI" => "Bellingham International", "BOI" => "Boise Airport",
    "BTV" => "Burlington International", "BZN" => "Bozeman Yellowstone International",
    "CDC" => "Cedar City Regional", "DEN" => "Denver International",
    "DRO" => "Durango–La Plata County", "EAT" => "Pangborn Memorial (Wenatchee)",
    "EGE" => "Eagle County Regional", "FCA" => "Glacier Park International",
    "FLG" => "Flagstaff Pulliam", "GEG" => "Spokane International",
    "GUC" => "Gunnison–Crested Butte Regional", "HDN" => "Yampa Valley Regional",
    "JAC" => "Jackson Hole Airport", "LWB" => "Greenbrier Valley",
    "MHT" => "Manchester–Boston Regional", "MMH" => "Mammoth Yosemite",
    "ONT" => "Ontario International", "PDX" => "Portland International",
    "PWM" => "Portland International Jetport", "RDM" => "Roberts Field (Redmond)",
    "RNO" => "Reno–Tahoe International", "SAF" => "Santa Fe Regional",
    "SEA" => "Seattle–Tacoma International", "SLC" => "Salt Lake City International",
    "SUN" => "Friedman Memorial (Sun Valley)", "TEX" => "Telluride Regional",
    "YCG" => "West Kootenay Regional (Castlegar)", "YKA" => "Kamloops Airport",
    "YLW" => "Kelowna International", "YQB" => "Québec City Jean Lesage International",
    "YUL" => "Montréal–Trudeau International", "YVR" => "Vancouver International",
    "YXC" => "Canadian Rockies International (Cranbrook)", "YYC" => "Calgary International",
"ABE" => "Lehigh Valley International",
    "AVL" => "Asheville Regional",
    "AVP" => "Wilkes-Barre/Scranton International",
    "BIL" => "Billings Logan International",
    "BUF" => "Buffalo Niagara International",
    "CHO" => "Charlottesville–Albemarle",
    "CKB" => "North Central West Virginia",
    "CLE" => "Cleveland Hopkins International",
    "CMX" => "Houghton County Memorial",
    "CVG" => "Cincinnati/Northern Kentucky International",
    "CWA" => "Central Wisconsin (Mosinee)",
    "DAY" => "Dayton International",
    "DLH" => "Duluth International",
    "ELP" => "El Paso International",
    "EWR" => "Newark Liberty International",
    "FAT" => "Fresno Yosemite International",
    "GJT" => "Grand Junction Regional",
    "IAD" => "Washington Dulles International",
    "LAS" => "Harry Reid International (Las Vegas)",
    "MDT" => "Harrisburg International",
    "MFR" => "Rogue Valley International–Medford",
    "MKE" => "Milwaukee Mitchell International",
    "MSO" => "Missoula Montana",
    "MSP" => "Minneapolis–Saint Paul International",
    "PIT" => "Pittsburgh International",
    "PLN" => "Pellston Regional",
    "RAP" => "Rapid City Regional",
    "SDF" => "Louisville Muhammad Ali International",
    "SMF" => "Sacramento International",
    "SYR" => "Syracuse Hancock International",
    "TRI" => "Tri-Cities (Tennessee)",
    "TVC" => "Cherry Capital (Traverse City)",
    "TYS" => "McGhee Tyson (Knoxville)",
    "YEG" => "Edmonton International",
    "YQL" => "Lethbridge",
    "YQQ" => "Comox Valley",
    "YYF" => "Penticton Regional",
    "YYZ" => "Toronto Pearson International",
    "PHL" => "Philadelphia International",
    "ORD" => "Chicago O'Hare International",
    "DTW" => "Detroit Metropolitan Wayne County",
    "ROC" => "Frederick Douglass Greater Rochester International",
    "ERI" => "Erie International",
    "CMH" => "John Glenn Columbus International",
    "STL" => "St. Louis Lambert International",
    "HVN" => "Tweed New Haven",
    "BGR" => "Bangor International",
    "RKD" => "Knox County Regional (Rockland)",
    "PVD" => "Rhode Island T. F. Green International",
    "RUT" => "Rutland Southern Vermont Regional",
    "ART" => "Watertown International",
    "SWF" => "New York Stewart International",
    "SLK" => "Adirondack Regional (Saranac Lake)",
    "AOO" => "Altoona Blair County",
    "SCE" => "State College Regional",
    "SHD" => "Shenandoah Valley Regional",
    "DBQ" => "Dubuque Regional",
    "DSM" => "Des Moines International",
    "AZO" => "Kalamazoo/Battle Creek International",
    "MQT" => "Marquette Sawyer Regional",
    "RHI" => "Rhinelander Oneida County",
    "IMT" => "Iron Mountain Ford",
    "MBS" => "MBS International (Saginaw)",
    "RST" => "Rochester International (Minnesota)",
    "BIS" => "Bismarck Municipal",
    "FSD" => "Sioux Falls Regional",
    "LSE" => "La Crosse Regional",
    "ATW" => "Appleton International",
    "IDA" => "Idaho Falls Regional",
    "TWF" => "Twin Falls Magic Valley Regional",
    "LWS" => "Lewiston Nez Perce County",
    "SMN" => "Salmon Lemhi County",
    "ROW" => "Roswell Air Center",
    "CPR" => "Casper-Natrona County International",
    "CDV" => "Cordova Merle K. (Mudhole) Smith",
    "BDL" => "Bradley International",
    "PQI" => "Presque Isle International",
    "AUG" => "Augusta State",
    "LEB" => "Lebanon Municipal",
    "MGW" => "Morgantown Municipal",
    "BKW" => "Raleigh County Memorial",
    "TVF" => "Thief River Falls Regional",
    "FAR" => "Fargo Hector International",
    "HIB" => "Hibbing Range Regional",
    "BRD" => "Brainerd Lakes Regional",
    "DVL" => "Devils Lake Regional",
    "MSN" => "Madison Dane County Regional",
    "EAU" => "Chippewa Valley Regional",
    "HLN" => "Helena Regional",
    "GTF" => "Great Falls International",
    "OGD" => "Ogden Hinckley",
    "LAR" => "Laramie Regional",
    "RIW" => "Central Wyoming Regional",
    "JNU" => "Juneau International",
    "PDT" => "Pendleton Eastern Oregon Regional",
    "MYL" => "McCall Municipal",
    "ALW" => "Walla Walla Regional",
    "CLT" => "Charlotte Douglas International",
    "ATL" => "Hartsfield–Jackson Atlanta International",
    "LAX" => "Los Angeles International",
    "JFK" => "John F. Kennedy International",
    "BOS" => "Boston Logan International",
    "CTS" => "New Chitose (Sapporo)", "HND" => "Tokyo Haneda",
    "GVA" => "Geneva Airport", "ZRH" => "Zurich Airport", "INN" => "Innsbruck Airport", "VCE" => "Venice Marco Polo",
    "SCL" => "Santiago International (Arturo Merino Benítez)", "CCP" => "Concepción Carriel Sur", "ZCO" => "Temuco La Araucanía",
    "BRC" => "San Carlos de Bariloche", "MDZ" => "Mendoza El Plumerillo", "CPC" => "Chapelco (San Martín de los Andes)",
    "USH" => "Ushuaia International", "CBR" => "Canberra Airport", "ZQN" => "Queenstown Airport", "CHC" => "Christchurch Airport"
  }.freeze

  # Rankings, "North American" wording, opening dates, and the Powder Calendar cover these countries only.
  # Resorts elsewhere get full pages but are grouped by country and ranked separately.
  NA_COUNTRIES = %w[USA Canada].freeze

  has_many :snow_forecasts, dependent: :destroy
  has_one :visit, class_name: "ResortVisit", dependent: :destroy

  scope :north_america, -> { where(country: NA_COUNTRIES) }
  scope :international, -> { where.not(country: NA_COUNTRIES) }

  validates :name, :slug, :latitude, :longitude, :nearest_airport_code, presence: true
  validates :slug, uniqueness: true

  FACT_FIELDS = %w[pass pass_note pass_source other_passes opening_date opening_status opening_source].freeze

  # Upserts every resort in db/resorts.yml by slug, merging sourced facts from db/resort_facts.yml.
  # Returns the resorts that were newly created.
  def self.sync_from_data_file!(path = DATA_FILE, facts_path = FACTS_FILE)
    facts = File.exist?(facts_path) ? YAML.load_file(facts_path, permitted_classes: [ Date ]) : {}
    checked_on = facts["checked_on"]
    resort_facts = facts.fetch("resorts", {}) || {}

    YAML.load_file(path).filter_map do |attrs|
      resort = find_or_initialize_by(slug: attrs.fetch("slug"))
      created = resort.new_record?
      fact = (resort_facts[attrs["slug"]] || {}).slice(*FACT_FIELDS)
      resort.update!(attrs.merge(fact).merge("facts_checked_on" => (checked_on if fact.any?)))
      resort if created
    end
  end

  # When opening dates were last rechecked (they change weekly in season; pass prices don't). Pass a hub slug to get
  # the later date its nearby list was rechecked on, if hub_openings_checked_on has one.
  def self.openings_checked_on(hub_slug = nil)
    facts = File.exist?(FACTS_FILE) ? YAML.load_file(FACTS_FILE, permitted_classes: [ Date ]) : {}
    hub_date = (facts["hub_openings_checked_on"] || {})[hub_slug] if hub_slug
    [ facts["openings_checked_on"], hub_date ].compact.max
  end

  # The date a page's own nearby open list was rechecked (hub_openings_checked_on), or nil when it has none. Pages without
  # one don't claim what is open, so they never show a stale date.
  def self.hub_openings_checked_on(slug)
    facts = File.exist?(FACTS_FILE) ? YAML.load_file(FACTS_FILE, permitted_classes: [ Date ]) : {}
    (facts["hub_openings_checked_on"] || {})[slug]
  end

  # { slug => [ { date:, note:, source: } ] } from db/resort_facts.yml weather_closures: days a resort said on its own
  # site that it is closed for weather. Read once per file change, since hub pages ask for every nearby resort.
  def self.weather_closures
    mtime = File.exist?(FACTS_FILE) ? File.mtime(FACTS_FILE) : nil
    return @weather_closures if @weather_closures && @weather_closures_mtime == mtime
    facts = mtime ? YAML.load_file(FACTS_FILE, permitted_classes: [ Date ]) : {}
    @weather_closures_mtime = mtime
    @weather_closures = (facts["weather_closures"] || {}).transform_values do |days|
      Array(days).filter_map { |d| { date: d["date"], note: d["note"], source: d["source"] } if d["date"].is_a?(Date) }
    end
  end

  # { slug => [ { from:, through:, note:, source: } ] } from db/resort_facts.yml forecast_checks: a dated outside
  # forecast (for example the National Weather Service) shown next to ours when the two are far apart.
  def self.forecast_checks
    mtime = File.exist?(FACTS_FILE) ? File.mtime(FACTS_FILE) : nil
    return @forecast_checks if @forecast_checks && @forecast_checks_mtime == mtime
    facts = mtime ? YAML.load_file(FACTS_FILE, permitted_classes: [ Date ]) : {}
    @forecast_checks_mtime = mtime
    @forecast_checks = (facts["forecast_checks"] || {}).transform_values do |rows|
      Array(rows).filter_map do |r|
        next unless r["from"].is_a?(Date) && r["through"].is_a?(Date)
        { from: r["from"], through: r["through"], note: r["note"], source: r["source"] }
      end
    end
  end

  def self.pass_prices
    facts = File.exist?(FACTS_FILE) ? YAML.load_file(FACTS_FILE, permitted_classes: [ Date ]) : {}
    { checked_on: facts["checked_on"], passes: facts.fetch("passes", {}) || {} }
  end

  # { resort_id => inches } projected over the forecast window, for every resort with forecast rows.
  def self.projected_totals(as_of = Date.current, days: 7)
    SnowForecast.where(forecast_date: forecast_window(as_of, days: days))
      .group(:resort_id).sum(:snowfall_inches)
      .transform_values { |v| v.to_f.round(1) }
  end

  # { resort_id => inches } at the summit over the forecast window.
  def self.projected_summit_totals(as_of = Date.current, days: 7)
    SnowForecast.where(forecast_date: forecast_window(as_of, days: days))
      .group(:resort_id).sum(:snowfall_summit_inches)
      .transform_values { |v| v.to_f.round(1) }
  end

  # { resort_id => inches } over the last 48 hours (the two days before today).
  # Snow in the last 48 hours: the station's measured number where we have a fresh one (MeasuredSnow),
  # otherwise the weather model's estimate for the last two days.
  # 2027-01-02: resorts with no snow station get no number at all. The model put 34.1" on Mountain High over a storm
  # the resort reported as about 1", and ChatGPT sends most of that page's visitors. Modelled snow is a forecast, not
  # snow that fell, so it is only shown as fallen where a station can check it.
  def self.recent_totals(as_of = Date.current)
    model = SnowForecast.where(forecast_date: (as_of - 2)..(as_of - 1), resort_id: snow_station_ids)
      .group(:resort_id).sum(:snowfall_inches)
      .transform_values { |v| v.to_f.round(1) }
    measured = where(measured_at: MeasuredSnow::FRESH.ago..).where.not(measured_48h_in: nil).pluck(:id, :measured_48h_in)
    model.merge(measured.to_h { |id, v| [ id, v.to_f ] })
  end

  # North American resorts with the most measured new snow in the last 24 hours (fresh station readings only).
  def self.most_new_snow(limit = 5, min_inches: 2)
    north_america.where(measured_at: MeasuredSnow::FRESH.ago..).where(measured_24h_in: min_inches..)
      .order(measured_24h_in: :desc, name: :asc).limit(limit)
  end

  # Ids of resorts with an approved SNOTEL station (PowderOdds.station).
  def self.snow_station_ids
    where(slug: PowderOdds.station_slugs).pluck(:id)
  end

  # True when an approved SNOTEL station can check this resort's new snow. Without one, past snow from the model
  # is not shown as snow that fell (see recent_totals).
  def snow_station?
    PowderOdds.station(self).present?
  end

  # A station reading from the last few hours (MeasuredSnow), so it can stand for "now".
  def measured_fresh?(now = Time.current)
    measured_at.present? && measured_at >= now - MeasuredSnow::FRESH
  end

  # The station's name, for "measured at ..." notes.
  def measured_station_name
    PowderOdds.station(self)&.dig("name")
  end

  # Season status for the snow report tile, from the sourced opening date in db/resort_facts.yml.
  # nil when no 2026-27 date is on file. A scheduled date that has passed is not shown as "open":
  # only a source saying it opened is.
  # When the next snow starts, from the stored hourly forecast: [time, snowing_now]. time is nil when it's
  # already snowing, when no snow is in the next 72 hours, or when the hours predate Unix times ("at").
  STORM_HOUR_INCHES = 0.2

  # The hours from now on (the stored list also keeps the last 12 hours), at most `limit` of them. The website shows
  # the next 72; the app's Plus forecast shows 14 days.
  def upcoming_hours(limit = 72, now = Time.current)
    Array(hourly_forecast).select { |h| h["at"] && h["at"] >= now.to_i - 3600 }.first(limit)
  end

  # Snow that fell in the 12 hours before `now`, for the 5 AM overnight alert: the station's measured number when
  # it's fresh (models often miss mountain storms), otherwise the model hours that have passed.
  def overnight_snow(now = Time.current)
    return measured_12h_in.to_f if measured_fresh?(now) && measured_12h_in
    Array(hourly_forecast).select { |h| h["at"] && h["at"] < now.to_i && h["at"] >= now.to_i - 12 * 3600 }
                          .sum { |h| h["snow_in"].to_f }.round(1)
  end

  # The resort's local time now, from the stored hours (each has its local "t" and Unix "at"); nil without them.
  def local_now(now = Time.current)
    h = Array(hourly_forecast).find { |x| x["at"] && x["t"] }
    return unless h
    offset = Time.utc(*h["t"].scan(/\d+/).map(&:to_i)).to_i - h["at"].to_i
    now.utc + offset
  end

  def snow_start(now = Time.current)
    hours = upcoming_hours(72, now)
    first = hours.find { |h| h["snow_in"].to_f >= STORM_HOUR_INCHES }
    return [ nil, false ] unless first
    first["at"] <= now.to_i ? [ nil, true ] : [ Time.at(first["at"]), false ]
  end

  # The resort's own "closed today for weather" notice for this date (db/resort_facts.yml weather_closures), or nil.
  # It expires by itself: an entry only ever covers its own date.
  def weather_closure(today = Date.current)
    Resort.weather_closures.fetch(slug, []).find { |c| c[:date] == today }
  end

  # A dated outside forecast check for today (db/resort_facts.yml forecast_checks), or nil. Expires after "through".
  def forecast_check(today = Date.current)
    Resort.forecast_checks.fetch(slug, []).find { |c| c[:from] <= today && today <= c[:through] }
  end

  # Open for the season and not closed for weather today. Use this for "is open" counts and lists.
  def open_today?(today = Date.current)
    opening_status == "opened" && !weather_closure(today)
  end

  def season_status(today = Date.current)
    return unless opening_date
    if opening_status == "opened" && weather_closure(today)
      return { label: "Closed today", detail: "Closed #{today.strftime("%b %-d")} for the storm, per the resort" }
    end
    if opening_status == "opened"
      { label: "Open", detail: "Opened #{opening_date.strftime("%b %-d")}" }
    elsif opening_status == "delayed"
      opening_date > today ? { label: "Opens #{opening_date.strftime("%b %-d")}", detail: "Opening delayed to #{opening_date.strftime("%B %-d")}" } :
                             { label: "Delayed", detail: "Opening delayed, no new date announced yet" }
    elsif opening_date > today
      { label: "Opens #{opening_date.strftime("%b %-d")}", detail: "Scheduled opening day" }
    else
      { label: opening_date.strftime("%b %-d"), detail: "Scheduled opening day" }
    end
  end

  # Short opening label for tables: "Opened Nov 13", "Scheduled Nov 25", "Delayed to Nov 27", "Delayed (no new date)".
  def opening_label
    return unless opening_date
    case opening_status
    when "opened" then "Opened #{opening_date.strftime("%b %-d")}"
    when "delayed" then opening_date > Date.current ? "Delayed to #{opening_date.strftime("%b %-d")}" : "Delayed (no new date)"
    else "Scheduled #{opening_date.strftime("%b %-d")}"
    end
  end

  # The station behind snow_depth_in: { "name", "miles", "elev", ... } or nil.
  def snow_depth_station
    PowderOdds.any_station(self) if snow_depth_in
  end

  def north_american?
    NA_COUNTRIES.include?(country)
  end

  def southern_hemisphere?
    latitude.to_f.negative?
  end

  # The directory a resort belongs to: its state or province in North America, its country elsewhere.
  def region_name
    north_american? ? state_province : country
  end

  def region_slug
    region_name.parameterize
  end

  # Resorts in the same directory region.
  def region_peers
    scope = north_american? ? Resort.where(state_province: state_province) : Resort.where(country: country)
    scope.where.not(id: id)
  end

  # Resorts this one is ranked against: North America, or everywhere else.
  def ranking_pool
    north_american? ? Resort.north_america : Resort.international
  end

  def market_label
    north_american? ? "North American" : "international"
  end

  def pass_label
    PASS_LABELS[pass]
  end

  # Passes someone can pick in the app or a crew: Epic, Ikon, Indy, Mountain Collective.
  PICKABLE_PASSES = { "epic" => "Epic", "ikon" => "Ikon", "indy" => "Indy", "mountain_collective" => "Mountain Collective" }.freeze

  def on_pass?(key)
    case key.to_s
    when "epic" then on_epic?
    when "ikon" then on_ikon?
    when "indy", "mountain_collective" then Array(other_passes).include?(key.to_s)
    else true # no pass picked: every resort counts
    end
  end

  def self.on_pass(key)
    all.select { |r| r.on_pass?(key) }
  end

  # Straight-line miles, good enough to sort "near me" (drive time is longer).
  def miles_from(lat, lng) = exact_miles_from(lat, lng).round

  # Unrounded, for sorting: neighbors like Alta and Snowbird are both "1 mile" from the Collins lift.
  def exact_miles_from(lat, lng)
    rad = Math::PI / 180
    dlat = (latitude.to_f - lat) * rad
    dlng = (longitude.to_f - lng) * rad
    a = Math.sin(dlat / 2)**2 + Math.cos(lat * rad) * Math.cos(latitude.to_f * rad) * Math.sin(dlng / 2)**2
    3958.8 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
  end

  def on_epic?
    %w[epic both].include?(pass)
  end

  def on_ikon?
    %w[ikon both].include?(pass)
  end

  # Months lifts typically run: Nov-May in the north, Jun-Oct in the south.
  def ski_season_months
    southern_hemisphere? ? (6..10).to_a : [ 11, 12, 1, 2, 3, 4, 5 ]
  end

  # 2026-12-18 (Justin OK): best-time pages stay in search only with measured snow-station odds or a record of search
  # visits (db/best_time_search_pages.yml). The other ~215 were mostly modeled data under a shared template, the
  # pattern Google's 12/2026 spam update cut. They stay live for people and links, with noindex and out of the sitemap.
  def best_time_in_search?
    odds, = PowderOdds.best(self)
    odds&.values&.any?(&:positive?) || self.class.best_time_search_slugs.include?(slug)
  end

  def self.best_time_search_slugs
    @best_time_search_slugs ||= Array(YAML.load_file(Rails.root.join("db/best_time_search_pages.yml"))["slugs"]).to_set
  end

  # Ski-season months ranked by share of a typical season's snowfall (modeled), e.g. [[1, 16.6], [3, 16.7], ...]
  # Shoulder months can model snowy at high summits while lifts are closed, so they're left out.
  def snowiest_months(limit = 3)
    (monthly_snow_share || {}).map { |m, v| [ m.to_i, v.to_f ] }
      .select { |m, _| ski_season_months.include?(m) }
      .sort_by { |_, v| -v }.first(limit)
  end

  # First full month of the season, used for "good snow early?" answers.
  def early_season_month
    southern_hemisphere? ? 6 : 12
  end

  # Use slug in URLs instead of id
  def to_param
    slug
  end

  def airport_name
    AIRPORTS.fetch(nearest_airport_code, nearest_airport_code)
  end

  # Halfway between base and summit: the elevation SnowWay's headline forecast uses.
  # What people type before "weather" when the resort name isn't it ("mammoth weather" 74k a month,
  # "aspen weather" 49k; DataForSEO 12/11). Used in the weather page title and H1.
  WEATHER_NAMES = { "mammoth-mountain" => "Mammoth", "aspen-snowmass" => "Aspen", "whistler-blackcomb" => "Whistler",
                    "taos-ski-valley" => "Taos Ski Valley", "palisades-tahoe" => "Palisades Tahoe" }.freeze

  def weather_name
    WEATHER_NAMES.fetch(slug, name)
  end

  def mid_elevation
    ((elevation_base.to_i + elevation_summit.to_i) / 2.0).round
  end

  def vertical_drop
    elevation_summit - elevation_base if elevation_summit && elevation_base
  end

  def location
    [ state_province, country ].compact.join(", ")
  end

  # Most recent time the forecast rows for this resort were written.
  def forecast_updated_at
    snow_forecasts.maximum(:created_at)
  end

  # Get total projected snowfall for next 7 days
  def projected_snowfall_7_day
    snow_forecasts
      .where(forecast_date: Resort.forecast_window)
      .sum(:snowfall_inches)
      .to_f
      .round(1)
  end

  # Get total snowfall from past 48 hours (yesterday and day before)
  def recent_snowfall_48h
    return 0.0 unless snow_station?
    snow_forecasts
      .where(forecast_date: 2.days.ago.to_date..Date.yesterday)
      .sum(:snowfall_inches)
      .to_f
      .round(1)
  end

  # Scope to order by most snow projected
  scope :by_most_snow, -> {
    left_joins(:snow_forecasts)
      .where(snow_forecasts: { forecast_date: Resort.forecast_window })
      .group(:id)
      .order(Arel.sql("COALESCE(SUM(snow_forecasts.snowfall_inches), 0) DESC"))
  }

  # Scope to order by most recent snowfall (past 48 hours)
  scope :by_recent_snow, -> {
    left_joins(:snow_forecasts)
      .where(snow_forecasts: { forecast_date: 2.days.ago.to_date..Date.yesterday })
      .group(:id)
      .order(Arel.sql("COALESCE(SUM(snow_forecasts.snowfall_inches), 0) DESC"))
  }

  # Get top resort by projected snowfall
  # A resort from what someone typed: "Vail", "vail", "Vail, CO" (iOS autofill adds the state), "Vail Mountain",
  # "Snowbird Utah". Exact name first, then the name with a trailing place dropped, then a unique prefix or slug.
  def self.match_name(typed)
    q = typed.to_s.squish.downcase
    return nil if q.blank?
    names = pluck(:id, :name).map { |id, n| [ id, n.downcase ] }
    tries = [ q, q.sub(/\s*[,(].*\z/, ""), q.sub(/\s+(mountain|resort|ski area|ski resort)\z/, "") ].uniq.reject(&:blank?)
    hit = tries.lazy.filter_map { |t| names.find { |_, n| n == t } }.first ||
          tries.lazy.filter_map { |t| (m = names.select { |_, n| n.start_with?(t) || t.start_with?("#{n} ") }).size == 1 ? m.first : nil }.first
    hit ? find(hit[0]) : find_by(slug: tries.last.parameterize)
  end

  def self.top_powder_destination
    north_america.by_most_snow.first
  end
end
