# Plain-English answers for city and "<town> weather" pages, built from the place's detailed forecast
# (SnowPlace#week, #day, #weekend, #next_snow). Snow means 0.1 inch or more, the smallest amount we show.
module SnowPlacesHelper
  SNOW_MIN = 0.1

  def place_sky(d) = WeatherData::WEATHER_CODES.dig(d.code, :description)
  def place_day_label(d) = d.date.strftime("%A, %b %-d")
  def place_temps(d) = d.high_f ? "high #{d.high_f}°F, low #{d.low_f}°F" : nil
  def place_chance(d) = d.respond_to?(:chance) && d.chance ? "#{d.chance}% chance of precipitation" : nil

  # "Yes. About 3.2" of snow is forecast in Boston in the next 7 days, the most on Tuesday, Dec 16 (2.1")."
  def week_snow_answer(pl)
    week = pl.week
    return nil if week.empty?
    total = week.sum(&:inches).round(1)
    if total < SNOW_MIN
      highs = week.filter_map(&:high_f)
      "No. The 7-day forecast for #{pl.name} has no snow#{highs.any? ? ", with highs from #{highs.min}°F to #{highs.max}°F" : ""}."
    else
      big = week.max_by(&:inches)
      snow_days = week.count { |d| d.inches >= SNOW_MIN }
      lead = total < 1 ? "A little. Only about #{inches(total)} of snow is forecast" : "Yes. About #{inches(total)} of snow is forecast"
      "#{lead} in #{pl.name} in the next 7 days, the most on #{place_day_label(big)} (#{inches(big.inches)})#{snow_days > 1 ? ", with snow on #{snow_days} days" : ""}."
    end
  end

  # "No. Friday, Dec 12: no snow forecast, high 41°F, low 30°F, 20% chance of precipitation."
  def tomorrow_snow_answer(pl)
    d = pl.day(pl.today + 1)
    return nil unless d
    details = [ place_sky(d)&.downcase, place_temps(d), place_chance(d) ].compact.join(", ")
    if d.inches >= SNOW_MIN
      "Yes. About #{inches(d.inches)} of snow is forecast in #{pl.name} tomorrow, #{place_day_label(d)}: #{details}."
    else
      "No snow is forecast in #{pl.name} tomorrow, #{place_day_label(d)}: #{details}."
    end
  end

  def weekend_snow_answer(pl)
    days = pl.weekend
    return nil if days.empty?
    total = days.sum(&:inches).round(1)
    parts = days.map { |d| "#{d.date.strftime("%A")} #{[ inches(d.inches) + " of snow", place_temps(d) ].compact.join(", ")}" }
    lead = total >= SNOW_MIN ? "About #{inches(total)} of snow is forecast in #{pl.name} this weekend." : "No snow is forecast in #{pl.name} this weekend."
    "#{lead} #{parts.join("; ")}."
  end

  # Weekend weather for "<town> weather" pages: sky, highs and lows, snow.
  def weekend_weather_answer(pl)
    days = pl.weekend
    return nil if days.empty?
    parts = days.map { |d| "#{d.date.strftime("%A")}: #{[ place_sky(d), place_temps(d), d.inches >= SNOW_MIN ? "#{inches(d.inches)} of snow" : "no snow" ].compact.join(", ")}" }
    "#{parts.join(". ")}. The forecast is from Open-Meteo for #{pl.name} and updates every 6 hours."
  end

  def next_snow_answer(pl)
    return nil if pl.days.empty?
    d = pl.next_snow
    if d.nil?
      "No snow is in the #{pl.ahead.size}-day forecast for #{pl.name}. Forecasts past 7 days are less reliable, so check back."
    elsif d.date == pl.today
      "Today. About #{inches(d.inches)} of snow is forecast in #{pl.name} today, #{place_day_label(d)}."
    else
      far = (d.date - pl.today).to_i > 7 ? " That is more than a week out, so it may change." : ""
      "The next snow in the forecast for #{pl.name} is #{place_day_label(d)}, about #{inches(d.inches)}.#{far}"
    end
  end

  # "Today: high 45°F, low 28°F, partly cloudy, no snow." for "<town> weather" descriptions.
  def today_weather_line(pl)
    d = pl.day(pl.today)
    return nil unless d
    "#{pl.name} weather today: #{[ place_temps(d), place_sky(d)&.downcase, d.inches >= SNOW_MIN ? "#{inches(d.inches)} of snow" : "no snow" ].compact.join(", ")}."
  end
end
