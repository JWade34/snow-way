require "net/http"

# New snow in the last 12, 24 and 48 hours, measured hourly by the resort's approved SNOTEL station (the same
# hand-picked stations as Powder Day Odds). Weather models often miss mountain storms: on 12/12/2026 the model
# said 0.7" at Vail while the Vail Mountain station gained 4" and McCoy Park (Beaver Creek) gained 9".
#
# New snow = depth now (median of the last 3 readings, to damp sensor jitter) minus the lowest depth in the
# window. Settling makes this a little low, never high. A gain only counts when the station's precipitation
# gauge also rose, so a bumped sensor isn't reported as snow. Stations are read in their own time zone
# (NRCS gives it as dataTimeZone), so "the last 24 hours" means the same thing everywhere.
module MeasuredSnow
  module_function

  API = "https://wcc.sc.egov.usda.gov/awdbRestApi/services/v1".freeze
  WINDOWS = { measured_12h_in: 12, measured_24h_in: 24, measured_48h_in: 48 }.freeze
  FRESH = 4.hours       # older readings than this aren't "now"
  MIN_PRECIP_IN = 0.05  # the gauge has to agree that something fell
  MAX_GAIN_IN = 60      # anything bigger is a broken sensor

  def refresh_all!(now = Time.current)
    by_triplet = Resort.all.filter_map { |r| (st = PowderOdds.station(r)) && [ st["triplet"], r.id ] }
      .group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
    return 0 if by_triplet.empty?

    zones = time_zones(by_triplet.keys)
    stations = fetch(by_triplet.keys, now) or return 0
    results = stations.to_h { |s| [ s["stationTriplet"], gains(s, zones[s["stationTriplet"]], now) ] }
    by_triplet.each do |triplet, ids|
      Resort.where(id: ids).update_all(results[triplet] || { measured_12h_in: nil, measured_24h_in: nil, measured_48h_in: nil, measured_at: nil })
    end
    results.compact.size
  end

  def fetch(triplets, now)
    uri = URI("#{API}/data?" + { stationTriplets: triplets.join(","), elements: "SNWD,PREC", duration: "HOURLY",
      beginDate: (now - 3.days).to_date.iso8601, endDate: (now + 1.day).to_date.iso8601 }.to_query)
    SnowDepth.fetch_json(uri)
  end

  # { triplet => hours offset from UTC } (NRCS reports SNOTEL hours in a fixed offset, usually -8).
  def time_zones(triplets)
    body = SnowDepth.fetch_json(URI("#{API}/stations?" + { stationTriplets: triplets.join(","), returnForecastPointMetadata: false }.to_query))
    Array(body).to_h { |s| [ s["stationTriplet"], s["dataTimeZone"] ] }
  end

  # { measured_12h_in:, measured_24h_in:, measured_48h_in:, measured_at: } or nil when the station is silent.
  def gains(station, zone, now)
    return unless zone.is_a?(Numeric)
    series = Array(station["data"]).to_h { |d| [ d.dig("stationElement", "elementCode"), readings(d["values"], zone) ] }
    depth, precip = series["SNWD"], series["PREC"]
    return if depth.blank? || depth.last[0] < now - FRESH

    latest_at = depth.last[0]
    current = depth.last(3).map(&:last).sort[depth.last(3).size / 2]
    WINDOWS.to_h do |col, hours|
      since = latest_at - hours.hours
      low = depth.select { |at, _| at >= since }.map(&:last).min
      rained = precip_rise(precip, since)
      gain = current - low
      [ col, gain.positive? && gain <= MAX_GAIN_IN && rained.to_f >= MIN_PRECIP_IN ? gain.round(1) : 0.0 ]
    end.merge(measured_at: latest_at)
  end

  # [[utc_time, value], ...] in time order, valid readings only.
  def readings(values, zone)
    Array(values).filter_map do |v|
      next unless v["value"].is_a?(Numeric) && v["value"] >= 0
      [ Time.utc(*v["date"].scan(/\d+/).map(&:to_i)) - zone.hours, v["value"].to_f ]
    end.sort_by(&:first)
  end

  def precip_rise(precip, since)
    window = Array(precip).select { |at, _| at >= since }.map(&:last)
    window.max - window.min if window.any?
  end
end
