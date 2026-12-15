# Snow forecast pages for places that aren't ski resorts (db/snow_places.yml), at /<slug>-snow-forecast.
# Forecast from PlaceForecast; measured snow on the ground from the nearby USDA SNOTEL station, cached 3 hours.
class SnowPlace
  FILE = Rails.root.join("db/snow_places.yml")

  attr_reader :slug, :data

  def self.data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? (YAML.load_file(FILE) || {}) : {}
  end

  def self.all = data.map { |slug, d| new(slug, d) }
  def self.slugs = data.keys
  def self.find(slug) = all.find { |p| p.slug == slug } || raise(ActiveRecord::RecordNotFound)

  def initialize(slug, data)
    @slug, @data = slug, data
  end

  def path = "/#{slug}-snow-forecast"
  # 2026-12-15 (Justin OK): Google cut the whole site ~90% on 12/12, likely the 12/8-9 spam update after ~500 template pages. Pages that earned ~0 Google clicks stay live for people, the app and links, but carry noindex and leave the sitemap, IndexNow and Bing submit. docs/growth/prune-proposal-2026-12-15.md
  # Kept in search: real demand plus the pages our widget pitches link to.
  SEARCH_SLUGS = %w[thompson-pass snoqualmie-pass stevens-pass donner-pass berthoud-pass rogers-pass blewett-pass big-bear lake-tahoe truckee].freeze
  def search? = SEARCH_SLUGS.include?(slug)
  def self.searchable = all.select(&:search?)
  def name = data["name"]
  def place = [ name, data["state"] ].compact.join(", ")
  def latitude = data["latitude"].to_f
  def longitude = data["longitude"].to_f
  def elevation_ft = data["elevation_ft"]
  def checked_on = Date.parse(data["checked_on"].to_s)
  %w[intro road road_source road_conditions_url road_conditions_label activities activities_source].each { |k| define_method(k) { data[k].presence } }
  def town? = data["town"] == true
  def facts = Array(data["facts"])
  def resorts = @resorts ||= Resort.where(slug: Array(data["resorts"])).index_by(&:slug).values_at(*Array(data["resorts"])).compact
  def average_snowfall = facts.find { |f| f["label"] == "Average snowfall" }
  # "5 miles away at 1,730 feet" or "at the pass, 3,940 feet"
  def station_where = station["miles"].to_i.zero? ? "at the pass, #{station["elevation_ft"].to_i.to_fs(:delimited)} feet" : "#{station["miles"]} #{station["miles"].to_i == 1 ? "mile" : "miles"} away at #{station["elevation_ft"].to_i.to_fs(:delimited)} feet"
  def sources = Array(data["sources"])
  def station = data["station"]
  # Official webcams: a page that lists them, and up to 3 public DOT still images ({label, image, page, credit}).
  def webcams_page = data["webcams_page"].presence
  def webcams_label = data["webcams_label"].presence || "#{name} webcams"
  def cams = Array(data["cams"]).select { |c| c["image"].to_s.start_with?("https://") }
  def webcams? = webcams_page.present? || cams.any?
  def snowmobile_town = data["snowmobile_town"].presence && SnowmobileTown.all.find { |t| t.slug == data["snowmobile_town"] }

  # City pages (city: true) answer "will it snow in <city> this week" with their own template. Towns with
  # weather_title: true target "<town> weather" in the title and add the hourly and 14-day forecast. Both use
  # PlaceForecast.detailed; passes keep the 7-day PlaceForecast.for.
  def city? = data["city"] == true
  def weather_title? = data["weather_title"] == true
  def detailed? = city? || weather_title?
  def short_name = data["short_name"].presence || name
  def self.cities = all.select(&:city?)
  # The city page for a /ski-resorts-near/<hub> or /ski-resorts-near-<city> page, if there is one.
  def self.city_for(slug) = cities.find { |c| [ c.data["hub"], c.data["closest"] ].include?(slug) }

  def forecast
    return @forecast if defined?(@forecast)
    @forecast = detailed? ? PlaceForecast.detailed(latitude, longitude) : nil
  end

  # [past 2 days, next 7 days] as PlaceForecast::Day, or [] if the forecast can't be reached.
  # Detailed places: the past 2 days and the next 14.
  def days = @days ||= detailed? ? (forecast&.days || []) : (PlaceForecast.for(latitude, longitude) || [])
  def today = forecast&.today || Date.current
  def ahead = detailed? ? days.select { |d| d.date >= today } : days.drop(2)
  def recent = detailed? ? days.select { |d| d.date < today }.last(2) : days.first(2)
  def week = ahead.first(7)
  def outlook = detailed? ? ahead.drop(7) : [] # days 8 to 14
  def hours = forecast ? forecast.hours.select { |h| h.at >= Time.now.to_i - 3600 }.first(48) : []
  def day(date) = ahead.find { |d| d.date == date }
  def next_snow = ahead.find { |d| d.inches >= 0.1 }
  # This weekend's forecast days: the coming Saturday and Sunday (just Sunday on a Sunday).
  def weekend = week.select { |d| d.date.saturday? || d.date.sunday? }.first(2)

  # The closest ski resorts as [resort, straight-line miles from the forecast point], nearest first.
  # Uses the page's own resorts list when it has one.
  def nearby_resorts(limit = 6)
    @nearby_resorts ||= begin
      list = resorts.any? ? resorts : Resort.north_america.where.not(latitude: nil).to_a
      list.map { |r| [ r, SkiHub.miles_between(latitude, longitude, r.latitude.to_f, r.longitude.to_f) ] }.sort_by(&:last).first(limit)
    end
  end

  # Link to the city's "ski resorts near" page as [path, label], or nil.
  def ski_near_link
    if (hub = SkiHub::HUBS.find { |h| h[:slug] == data["hub"] })
      [ "/ski-resorts-near/#{hub[:slug]}", "Ski resorts near #{hub[:city]}" ]
    elsif data["closest"] && (c = ClosestResorts.all.find { |p| p.slug == data["closest"] })
      [ c.link_path, "Ski resorts near #{c.name}" ]
    end
  end
  def week_total = week.sum(&:inches).round(1)
  def biggest_day = week.max_by(&:inches)

  # { depth:, on:, since:, was: } inches and dates from the SNOTEL station, or nil. Cached 3 hours; a failed
  # lookup is cached as :none for 30 minutes so a slow or down USDA API can't stall every page view.
  def measured
    return if station.nil? || Rails.env.test?
    key = "snow_place/#{slug}/measured/#{Date.current}"
    cached = Rails.cache.read(key)
    return (cached == :none ? nil : cached) unless cached.nil?
    return if Rails.cache.read("snow_place/snotel_down") # one failure pauses lookups for every place
    value = fetch_measured
    Rails.cache.write("snow_place/snotel_down", true, expires_in: 30.minutes) unless value || @no_data
    Rails.cache.write(key, value || :none, expires_in: value ? 3.hours : 30.minutes)
    value
  end

  private

  def fetch_measured
    uri = URI("https://wcc.sc.egov.usda.gov/awdbRestApi/services/v1/data?" + { stationTriplets: station["triplet"], elements: "SNWD",
      duration: "DAILY", beginDate: (Date.current - 10).iso8601, endDate: Date.current.iso8601 }.to_query)
    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 2, read_timeout: 3) { |http| http.get(uri.request_uri) }
    return unless res.is_a?(Net::HTTPSuccess)
    @no_data = true # the API answered; a station with no recent reading is not an outage
    values = Array(JSON.parse(res.body).dig(0, "data", 0, "values")).select { |v| v["value"].is_a?(Numeric) && v["value"] >= 0 }.sort_by { |v| v["date"] }
    return if values.empty?
    latest = values.last
    on = Date.parse(latest["date"])
    return if on < Date.current - 4
    prior = values.find { |v| Date.parse(v["date"]) >= on - 7 }
    { depth: latest["value"].round, on: on, since: prior && Date.parse(prior["date"]), was: prior && prior["value"].round }
  rescue StandardError => e
    Rails.logger.error("SNOTEL fetch failed for #{slug}: #{e.message}")
    nil
  end
end
