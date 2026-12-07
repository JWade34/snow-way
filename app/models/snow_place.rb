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
  def snowmobile_town = data["snowmobile_town"].presence && SnowmobileTown.all.find { |t| t.slug == data["snowmobile_town"] }

  # [past 2 days, next 7 days] as PlaceForecast::Day, or [] if the forecast can't be reached.
  def days = @days ||= PlaceForecast.for(latitude, longitude) || []
  def recent = days.first(2)
  def week = days.drop(2).first(7)
  def week_total = week.sum(&:inches).round(1)
  def biggest_day = week.max_by(&:inches)

  # { depth: inches, on: Date, week_ago: inches or nil } from the SNOTEL station, or nil.
  def measured
    return if station.nil? || Rails.env.test?
    Rails.cache.fetch("snow_place/#{slug}/measured/#{Date.current}", expires_in: 3.hours, skip_nil: true) do
      uri = URI("https://wcc.sc.egov.usda.gov/awdbRestApi/services/v1/data?" + { stationTriplets: station["triplet"], elements: "SNWD",
        duration: "DAILY", beginDate: (Date.current - 10).iso8601, endDate: Date.current.iso8601 }.to_query)
      body = SnowDepth.fetch_json(uri)
      values = Array(body&.dig(0, "data", 0, "values")).select { |v| v["value"].is_a?(Numeric) && v["value"] >= 0 }.sort_by { |v| v["date"] }
      next nil if values.empty?
      latest = values.last
      on = Date.parse(latest["date"])
      next nil if on < Date.current - 4
      prior = values.find { |v| Date.parse(v["date"]) >= on - 7 }
      { depth: latest["value"].round, on: on, since: prior && Date.parse(prior["date"]), was: prior && prior["value"].round }
    end
  end
end
