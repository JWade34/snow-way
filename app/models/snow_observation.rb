require "net/http"

# Measured snow at each resort's approved station, one row per day, kept forever for forecast verification.
# SNOTEL (West): snow depth and snow water at midnight; new snow on day D is roughly depth(D+1) - depth(D). Each SNOTEL
# row also keeps NRCS's median snow water for that station and calendar date (their normals), for "% of median".
# NOAA co-op (East and the rest): the observer's 24-hour snowfall, read in the morning, plus depth.
class SnowObservation < ApplicationRecord
  belongs_to :resort

  LOOKBACK_DAYS = 7 # re-read a week so late or corrected readings fill in

  def self.record!(as_of = Date.current)
    rows = snotel_rows(as_of) + noaa_rows(as_of)
    now = Time.current
    rows.each_slice(1000) { |batch| upsert_all(batch.map { |r| r.merge(created_at: now, updated_at: now) }, unique_by: [ :resort_id, :observed_on ], update_only: %i[snow_depth_in swe_in new_snow_in median_swe_in]) }
    rows.size
  end

  def self.snotel_rows(as_of)
    by_triplet = Resort.all.filter_map { |r| (st = PowderOdds.station(r)) && [ st["triplet"], r.id ] }
      .group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
    return [] if by_triplet.empty?

    uri = URI("https://wcc.sc.egov.usda.gov/awdbRestApi/services/v1/data?" + {
      stationTriplets: by_triplet.keys.join(","), elements: "SNWD,WTEQ", duration: "DAILY",
      beginDate: (as_of - LOOKBACK_DAYS).iso8601, endDate: as_of.iso8601, centralTendencyType: "MEDIAN" }.to_query)
    body = SnowDepth.fetch_json(uri) or return []
    body.flat_map do |station|
      by_date = Hash.new { |h, k| h[k] = {} }
      Array(station["data"]).each do |series|
        col = { "SNWD" => :snow_depth_in, "WTEQ" => :swe_in }[series.dig("stationElement", "elementCode")] or next
        Array(series["values"]).each do |v|
          by_date[v["date"]][col] = v["value"] if v["value"].is_a?(Numeric) && v["value"] >= 0
          by_date[v["date"]][:median_swe_in] = v["median"] if col == :swe_in && v["median"].is_a?(Numeric) && v["median"] >= 0
        end
      end
      Array(by_triplet[station["stationTriplet"]]).flat_map do |resort_id|
        by_date.map { |date, vals| { resort_id:, observed_on: Date.parse(date), source: "snotel", station_id: station["stationTriplet"], snow_depth_in: vals[:snow_depth_in], swe_in: vals[:swe_in], median_swe_in: vals[:median_swe_in], new_snow_in: nil } }
      end
    end
  end

  def self.noaa_rows(as_of)
    Resort.all.flat_map do |r|
      st = PowderOdds.weather_station(r) or next []
      body = SnowDepth.fetch_json(URI("https://data.rcc-acis.org/StnData"),
        { sid: st["sid"], sdate: (as_of - LOOKBACK_DAYS).iso8601, edate: as_of.iso8601, elems: [ { name: "snow" }, { name: "snwd" } ] }) or next []
      Array(body["data"]).filter_map do |date, snow, depth|
        snow, depth = acis_inches(snow), acis_inches(depth)
        next if snow.nil? && depth.nil?
        { resort_id: r.id, observed_on: Date.parse(date), source: "noaa", station_id: st["sid"].to_s, snow_depth_in: depth, swe_in: nil, median_swe_in: nil, new_snow_in: snow }
      end
    end
  end

  # "T" (trace) is 0; "M" (missing) and flagged junk are nil.
  def self.acis_inches(value)
    return 0.0 if value == "T"
    value.to_s.match?(/\A\d+(\.\d+)?\z/) ? value.to_f : nil
  end
end
