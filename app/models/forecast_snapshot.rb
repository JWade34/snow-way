# One day's published forecast for one resort, frozen at the moment we took it. SnowForecast rows are replaced on
# every refresh; these never change, so we can score what we said against what the stations measured.
class ForecastSnapshot < ApplicationRecord
  belongs_to :resort

  MAX_LEAD_DAYS = 15

  # Copies today's forecast for every resort. Safe to run more than once a day: the first copy of the day wins.
  def self.capture!(issued_on = Time.current.in_time_zone("America/Denver").to_date)
    now = Time.current
    rows = SnowForecast.where(forecast_date: issued_on..(issued_on + MAX_LEAD_DAYS)).map do |f|
      { resort_id: f.resort_id, issued_on:, valid_on: f.forecast_date, lead_days: (f.forecast_date - issued_on).to_i,
        snowfall_inches: f.snowfall_inches, snowfall_summit_inches: f.snowfall_summit_inches,
        temp_high_f: f.temp_high_f, temp_low_f: f.temp_low_f, fetched_at: f.fetched_at || f.updated_at,
        created_at: now, updated_at: now }
    end
    rows.each_slice(1000) { |batch| insert_all(batch, unique_by: :index_forecast_snapshots_unique) }
    rows.size
  end
end
