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
end
