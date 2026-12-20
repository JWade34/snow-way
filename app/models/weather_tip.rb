# One quiet sentence under a 7-day forecast, only when the weather calls for gear: a very cold day, a big snow day,
# or a windy one. The gear name links to Amazon (Justin 12/19: helpful and subtle, never "click here").
# Coldest day wins, then the biggest snow day, then wind. Nothing on mild, calm weeks.
class WeatherTip
  Day = Struct.new(:date, :low_f, :wind_mph, :inches, keyword_init: true)
  Tip = Struct.new(:lead, :link_text, :query, :tail, keyword_init: true)

  COLD_F = 10
  SNOW_IN = 6
  WIND_MPH = 30

  def self.for(days)
    days = Array(days).compact
    if (d = days.select { |x| x.low_f && x.low_f <= COLD_F }.min_by(&:low_f))
      # The $50 value pick is from the best-heated-socks guide (Outdoor Life).
      Tip.new(lead: "#{day(d)}'s low is #{d.low_f}°F. On days that cold, ", link_text: "heated socks", query: "heated socks for skiing",
              tail: " keep toes warm on the lift; Outdoor Life's value pick runs about $50.")
    elsif (d = days.select { |x| x.inches.to_f >= SNOW_IN }.max_by { |x| x.inches.to_f })
      Tip.new(lead: "#{day(d)} could bring #{d.inches.to_f.round}\" of snow. Storm days are flat light, and a ", link_text: "low-light goggle lens",
              query: "low light ski goggle lens", tail: " helps you see the bumps.")
    elsif (d = days.select { |x| x.wind_mph && x.wind_mph >= WIND_MPH }.max_by(&:wind_mph))
      Tip.new(lead: "Wind reaches #{d.wind_mph} mph on #{day(d)}. A ", link_text: "neck gaiter", query: "ski neck gaiter",
              tail: " keeps it off your face on the lift.")
    end
  end

  def self.day(d) = d.date == Date.current ? "Today" : d.date.strftime("%A")
  private_class_method :day

  def self.from_forecasts(forecasts)
    forecasts.map { |f| Day.new(date: f.forecast_date, low_f: f.temp_low_f, wind_mph: f.wind_max_mph, inches: f.snowfall_inches) }
  end
end
