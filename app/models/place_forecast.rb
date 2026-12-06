require "net/http"
require "json"

# Snow forecast for any point (lat/lon), for the place widget at /embed/forecast. Same snow rule as resorts
# (SnowForecast.daily_snowfall). Points are rounded to 0.1 degree and cached 6 hours, so many sites embedding nearby
# spots share one Open-Meteo call (free tier, 10,000 a day).
class PlaceForecast
  Day = Data.define(:date, :inches)

  def self.for(lat, lon)
    lat, lon = lat.to_f.round(1), lon.to_f.round(1)
    key = "place_forecast/v1/#{lat}/#{lon}"
    days = Rails.cache.read(key)
    return days if days
    days = fetch(lat, lon)
    Rails.cache.write(key, days, expires_in: 6.hours) if days.present?
    days
  end

  # [past 2 days..., next 7 days] as Day, or nil when the API fails.
  def self.fetch(lat, lon)
    uri = URI("https://api.open-meteo.com/v1/forecast")
    uri.query = URI.encode_www_form(latitude: lat, longitude: lon,
      daily: "snowfall_sum", hourly: "temperature_2m,precipitation",
      timezone: "auto", forecast_days: 7, past_days: 2)
    response = Net::HTTP.get_response(uri)
    return nil unless response.is_a?(Net::HTTPSuccess)
    body = JSON.parse(response.body)
    SnowForecast.daily_snowfall(body["daily"], body["hourly"]).map { |d| Day.new(Date.parse(d[:forecast_date].to_s), d[:snowfall_inches].to_f) }
  rescue StandardError => e
    Rails.logger.error "Place forecast failed for #{lat},#{lon}: #{e.message}"
    nil
  end
end
