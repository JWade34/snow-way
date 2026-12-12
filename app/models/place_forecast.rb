require "net/http"
require "json"

# Snow forecast for any point (lat/lon), for the place widget at /embed/forecast. Same snow rule as resorts
# (SnowForecast.daily_snowfall). Points are rounded to 0.1 degree and cached 6 hours, so many sites embedding nearby
# spots share one Open-Meteo call (free tier, 10,000 a day).
class PlaceForecast
  Day = Data.define(:date, :inches, :high_f, :low_f, :wind_mph, :code) do
    def initialize(date:, inches:, high_f: nil, low_f: nil, wind_mph: nil, code: nil) = super
  end

  def self.for(lat, lon)
    lat, lon = lat.to_f.round(1), lon.to_f.round(1)
    key = "place_forecast/v2/#{lat}/#{lon}"
    days = Rails.cache.read(key)
    return days if days
    refresh(lat, lon)
  end

  # Fetches and caches the forecast. WarmSnowPlacesJob runs this every 6 hours so pages never wait on the API;
  # the cache outlives the schedule by an hour so there is no gap between runs.
  def self.refresh(lat, lon)
    lat, lon = lat.to_f.round(1), lon.to_f.round(1)
    days = fetch(lat, lon)
    Rails.cache.write("place_forecast/v2/#{lat}/#{lon}", days, expires_in: 7.hours) if days.present?
    days
  end

  # [past 2 days..., next 7 days] as Day, or nil when the API fails.
  def self.fetch(lat, lon)
    return nil if Rails.env.test? # tests stub PlaceForecast.for; never call the API
    uri = URI("https://api.open-meteo.com/v1/forecast")
    uri.query = URI.encode_www_form(latitude: lat, longitude: lon,
      daily: "snowfall_sum,temperature_2m_max,temperature_2m_min,wind_speed_10m_max,weather_code", hourly: "temperature_2m,precipitation",
      timezone: "auto", forecast_days: 7, past_days: 2)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 3, read_timeout: 6) { |http| http.get(uri.request_uri) }
    return nil unless response.is_a?(Net::HTTPSuccess)
    body = JSON.parse(response.body)
    SnowForecast.daily_snowfall(body["daily"], body["hourly"]).map do |d|
      Day.new(date: Date.parse(d[:forecast_date].to_s), inches: d[:snowfall_inches].to_f, high_f: d[:temp_high_f], low_f: d[:temp_low_f],
        wind_mph: d[:wind_max_mph], code: d[:weather_code])
    end
  rescue StandardError => e
    Rails.logger.error "Place forecast failed for #{lat},#{lon}: #{e.message}"
    nil
  end

  # The longer forecast for city pages and "<town> weather" pages: the past 2 days and the next 14, with each day's
  # chance of precipitation, plus the next ~60 hours hour by hour. One Open-Meteo call per place, cached like the above.
  DetailDay = Data.define(:date, :inches, :high_f, :low_f, :wind_mph, :code, :chance, :precip_in)
  Hour = Data.define(:at, :time, :temp_f, :snow_in, :precip_in, :chance, :code) # at: Unix time; time: local "2026-12-11T14:00"
  Detail = Data.define(:days, :hours, :utc_offset) do
    def today = (Time.now.utc + utc_offset).to_date # the place's own calendar day
  end
  HOURS_KEPT = 60 # 48 to show, plus slack for a cache up to 7 hours old

  def self.detailed(lat, lon)
    lat, lon = lat.to_f.round(1), lon.to_f.round(1)
    Rails.cache.read("place_forecast/detail/v1/#{lat}/#{lon}") || refresh_detailed(lat, lon)
  end

  def self.refresh_detailed(lat, lon)
    lat, lon = lat.to_f.round(1), lon.to_f.round(1)
    detail = fetch_detailed(lat, lon)
    Rails.cache.write("place_forecast/detail/v1/#{lat}/#{lon}", detail, expires_in: 7.hours) if detail&.days.present?
    detail
  end

  def self.fetch_detailed(lat, lon)
    return nil if Rails.env.test? # tests stub PlaceForecast.detailed; never call the API
    uri = URI("https://api.open-meteo.com/v1/forecast")
    uri.query = URI.encode_www_form(latitude: lat, longitude: lon,
      daily: "snowfall_sum,temperature_2m_max,temperature_2m_min,wind_speed_10m_max,weather_code,precipitation_probability_max,precipitation_sum",
      hourly: "temperature_2m,precipitation,snowfall,precipitation_probability,weather_code", timezone: "auto", forecast_days: 14, past_days: 2)
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 3, read_timeout: 6) { |http| http.get(uri.request_uri) }
    return nil unless response.is_a?(Net::HTTPSuccess)
    parse_detailed(JSON.parse(response.body))
  rescue StandardError => e
    Rails.logger.error "Detailed place forecast failed for #{lat},#{lon}: #{e.message}"
    nil
  end

  # Same snow rule as every other forecast on the site (SnowForecast.daily_snowfall): the model's snowfall, else
  # precipitation in freezing hours at 7:1, never rain.
  def self.parse_detailed(body, now: Time.now)
    daily, hourly, offset = body["daily"], body["hourly"] || {}, body["utc_offset_seconds"].to_i
    days = SnowForecast.daily_snowfall(daily, hourly).each_with_index.map do |d, i|
      DetailDay.new(date: Date.parse(d[:forecast_date].to_s), inches: d[:snowfall_inches].to_f, high_f: d[:temp_high_f], low_f: d[:temp_low_f],
        wind_mph: d[:wind_max_mph], code: d[:weather_code], chance: daily["precipitation_probability_max"]&.dig(i),
        precip_in: daily["precipitation_sum"]&.dig(i)&.then { |mm| (mm * 0.0393701).round(2) })
    end
    start = now.to_i - 3600
    hours = Array(hourly["time"]).each_index.filter_map do |i|
      time = hourly["time"][i]
      at = Time.utc(*time.scan(/\d+/).map(&:to_i)).to_i - offset
      next if at < start
      temp = hourly["temperature_2m"]&.dig(i)
      precip = hourly["precipitation"]&.dig(i).to_f
      snow_cm = hourly["snowfall"]&.dig(i).to_f
      snow_cm = precip * SnowForecast::SNOW_CM_PER_MM if snow_cm <= 0 && temp && temp <= 0 && precip > 0
      Hour.new(at: at, time: time, temp_f: SnowForecast.c_to_f(temp), snow_in: (snow_cm * 0.393701).round(1),
        precip_in: (precip * 0.0393701).round(2), chance: hourly["precipitation_probability"]&.dig(i), code: hourly["weather_code"]&.dig(i))
    end.first(HOURS_KEPT)
    Detail.new(days: days, hours: hours, utc_offset: offset)
  end
end
