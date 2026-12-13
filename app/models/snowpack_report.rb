# Snowpack today at each resort's measured station, for /ski-resort-snowpack. Reads SnowObservation (filled daily by
# ForecastVerificationJob), so the page never calls an outside API.
# - SNOTEL (USDA NRCS, the West): automated snow depth and snow water equivalent near mid-mountain, plus NRCS's own
#   median snow water for that station and calendar date, so "% of median" is NRCS's normal, not ours.
# - NOAA (co-op and CoCoRaHS observers, mostly the East and Canada): depth on the ground, usually at the base or in the
#   valley, and the observer's 24-hour snowfall. Measured differently and lower down, so it is never ranked with SNOTEL.
class SnowpackReport
  FRESH_DAYS = 3 # older readings are dropped so the page never shows a stale number
  MIN_MEDIAN_IN = 1.0 # below this, % of median swings wildly (120% of 0.2" is not news)
  NRCS_URL = "https://wcc.sc.egov.usda.gov/".freeze
  NRCS_MAP_URL = "https://nwcc-apps.sc.egov.usda.gov/imap/".freeze # NRCS Snow and Water Interactive Map
  ACIS_URL = "https://www.rcc-acis.org/".freeze

  Row = Struct.new(:resort, :source, :station_id, :station_name, :station_elev, :observed_on, :depth_in, :swe_in,
                   :median_swe_in, :new_snow_in, keyword_init: true) do
    def snotel? = source == "snotel"
    def state = resort.state_province

    # Snow water as a percent of the NRCS median for the date, or nil early in the season or with no median.
    def pct_of_median
      return unless snotel? && swe_in && median_swe_in.to_f >= MIN_MEDIAN_IN
      (swe_in / median_swe_in * 100).round
    end

    def station_url
      "https://wcc.sc.egov.usda.gov/nwcc/site?sitenum=#{station_id.split(":").first}" if snotel?
    end

    def station_label = [ station_name, ("#{station_elev.to_i.to_fs(:delimited)} ft" if station_elev) ].compact.join(", ")
  end

  attr_reader :today, :rows

  def self.current(today = Date.current) = new(today)

  # One resort's row (or nil), for that resort's own pages. Reads only its observations.
  def self.for(resort, today = Date.current) = new(today, resort: resort).rows.first

  def initialize(today, resort: nil)
    @today = today
    @resort = resort
    @rows = build_rows
  end

  def any? = rows.any?
  # The latest SNOTEL day (NOAA observers often report a day later), or the latest day of any reading.
  def as_of = (rows.select(&:snotel?).presence || rows).map(&:observed_on).max

  # SNOTEL rows, deepest first. This is the snowpack ranking.
  def snotel = rows.select(&:snotel?).sort_by { |r| [ -r.depth_in.to_f, -r.swe_in.to_f, r.resort.name ] }
  def noaa = rows.reject(&:snotel?).sort_by { |r| [ -r.depth_in.to_f, r.resort.name ] }
  def deepest(n = 3) = snotel.select(&:depth_in).first(n)

  # { state => rows }, alphabetical. Within a state, SNOTEL rows (deepest first), then NOAA rows.
  def by_state
    rows.group_by(&:state).sort_by(&:first).to_h
      .transform_values { |list| list.sort_by { |r| [ r.snotel? ? 0 : 1, -r.depth_in.to_f, r.resort.name ] } }
  end

  # SNOTEL resorts with a usable median, best % of median first. Resorts that share a station each count once.
  def rated(list = snotel) = list.select(&:pct_of_median).sort_by { |r| [ -r.pct_of_median, r.resort.name ] }

  # The middle resort's % of median, or nil until at least 3 different stations are rated.
  def typical_pct(list = snotel)
    pcts = rated(list).map(&:pct_of_median).sort
    pcts[pcts.size / 2] if rated(list).map(&:station_id).uniq.size >= 3
  end

  def above_median(list = snotel) = rated(list).count { |r| r.pct_of_median >= 100 }
  def below_median(list = snotel) = rated(list).count { |r| r.pct_of_median < 100 }

  # [[state, middle % of median, resorts rated]] for states with 3+ rated stations, best first.
  def state_medians
    snotel.group_by(&:state).filter_map { |state, list| (pct = typical_pct(list)) && [ state, pct, rated(list).size ] }
      .sort_by { |state, pct, _| [ -pct, state ] }
  end

  # The resorts furthest behind their median for the date.
  def furthest_behind(n = 3) = rated.last(n).reverse

  private

  def build_rows
    scope = SnowObservation.includes(:resort).where(observed_on: (today - FRESH_DAYS - 1)..today)
    scope = scope.where(resort_id: @resort.id) if @resort
    obs = scope.order(:observed_on).to_a
    obs.group_by(&:resort_id).filter_map do |_, list|
      current = list.reverse.find { |o| o.observed_on >= today - FRESH_DAYS && (o.snow_depth_in || o.swe_in) } or next
      prev = list.find { |o| o.observed_on == current.observed_on - 1 }
      station = station_for(current)
      Row.new(resort: current.resort, source: current.source, station_id: current.station_id,
              station_name: station&.dig("name") || current.station_id, station_elev: station&.dig("elev"),
              observed_on: current.observed_on, depth_in: current.snow_depth_in&.to_f, swe_in: current.swe_in&.to_f,
              median_swe_in: current.median_swe_in&.to_f, new_snow_in: new_snow(current, prev))
    end
  end

  # NOAA: the observer's 24-hour snowfall. SNOTEL: the rise in depth since the day before (settling can hide light snow).
  def new_snow(current, prev)
    return current.new_snow_in&.to_f unless current.source == "snotel"
    return unless prev&.snow_depth_in && current.snow_depth_in
    [ current.snow_depth_in - prev.snow_depth_in, 0 ].max.to_f
  end

  def station_for(obs)
    st = obs.source == "snotel" ? PowderOdds.stations[obs.resort.slug] : PowderOdds.weather_stations[obs.resort.slug]
    return unless st.is_a?(Hash)
    st if (st["triplet"] || st["sid"]).to_s == obs.station_id
  end
end
