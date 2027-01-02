# Plain-English, data-backed answers about one resort's snow outlook.
# Shared by the resort page (answer block + FAQ + FAQPage schema) and /llms-full.txt,
# so what search engines and AI crawlers read always matches what people see.
class ResortSummary
  include ActionView::Helpers::NumberHelper

  SNOW_DAY_INCHES = 1.0
  PEER_LIMIT = 5

  attr_reader :resort, :as_of

  # totals: Resort.projected_totals, passed in so a list of summaries shares one query.
  def initialize(resort, totals: nil, totals_14: nil, summit_totals: nil, as_of: Date.current)
    @resort = resort
    @as_of = as_of
    @totals = totals
    @totals_14 = totals_14
    @summit_totals = summit_totals
  end

  # 7-day total at the summit (headline numbers are mid-mountain).
  def summit_total
    (@summit_totals ||= Resort.projected_summit_totals(as_of)).fetch(resort.id, 0.0)
  end

  def summit_note
    summit_total > total ? " (#{inches(summit_total)} at the summit)" : ""
  end

  def totals
    @totals ||= Resort.projected_totals(as_of)
  end

  def totals_14
    @totals_14 ||= Resort.projected_totals(as_of, days: 14)
  end

  def total_14
    totals_14.fetch(resort.id, 0.0)
  end

  # Days 8-14: longer-range and less reliable, shown separately from the 7-day ranking.
  def extended_forecasts
    @extended_forecasts ||= resort.snow_forecasts
      .select { |f| ((as_of + 7)..(as_of + 13)).cover?(f.forecast_date) }
      .sort_by(&:forecast_date)
  end

  # Forecast rows for the next 7 days, in date order.
  def forecasts
    @forecasts ||= resort.snow_forecasts
      .select { |f| Resort.forecast_window(as_of).cover?(f.forecast_date) }
      .sort_by(&:forecast_date)
  end

  def total
    totals.fetch(resort.id, 0.0)
  end

  # Measured by the resort's station when we have a fresh reading (MeasuredSnow), else the model's estimate.
  def measured?
    resort.measured_fresh? && !resort.measured_24h_in.nil?
  end

  # Past snow from the model shows only where a station can check it (Resort.recent_totals, 2027-01-02).
  def past_snow?
    measured? || resort.snow_station?
  end

  def recent
    return resort.measured_48h_in.to_f if measured? && resort.measured_48h_in
    return 0.0 unless past_snow?
    @recent ||= resort.snow_forecasts
      .select { |f| ((as_of - 2)..(as_of - 1)).cover?(f.forecast_date) }
      .sum { |f| f.snowfall_inches.to_f }.round(1)
  end

  def past_days(days)
    resort.snow_forecasts.select { |f| ((as_of - days)..(as_of - 1)).cover?(f.forecast_date) }
  end

  def last_24h
    return resort.measured_24h_in.to_f if measured?
    return 0.0 unless past_snow?
    past_days(1).sum { |f| f.snowfall_inches.to_f }.round(1)
  end

  # Only reported when every one of the last 7 days has a row.
  def last_7_days
    return unless past_snow?
    rows = past_days(7)
    return unless rows.map(&:forecast_date).uniq.size == 7
    model = rows.sum { |f| f.snowfall_inches.to_f }.round(1)
    measured? && resort.measured_48h_in ? [ model, resort.measured_48h_in.to_f ].max : model
  end

  def today
    forecasts.find { |f| f.forecast_date == as_of }
  end

  def conditions?
    resort.conditions_at.present? && resort.conditions_at > 1.day.ago && !resort.current_temp_f.nil?
  end

  def weather_description
    WeatherData::WEATHER_CODES.dig(resort.current_weather_code, :description)
  end

  def conditions_sentence
    return unless conditions?

    sky = weather_description ? "#{weather_description.downcase}, " : ""
    "Right now at mid-mountain it's #{resort.current_temp_f}°F, #{sky}with #{resort.current_wind_mph} mph wind."
  end

  def rank
    pool_totals.values.count { |v| v > total } + 1
  end

  def ranked_count
    pool_totals.size
  end

  # Totals for the resorts this one is ranked against (North America, or international).
  def pool_totals
    @pool_totals ||= totals.slice(*resort.ranking_pool.ids)
  end

  def biggest_day
    day = forecasts.max_by { |f| f.snowfall_inches.to_f }
    day if day && day.snowfall_inches.to_f > 0
  end

  def next_snow_day
    forecasts.find { |f| f.snowfall_inches.to_f >= SNOW_DAY_INCHES }
  end

  def forecast_through
    Resort.forecast_window(as_of).last
  end

  def updated_at
    @updated_at ||= resort.snow_forecasts.map(&:created_at).max
  end

  def has_forecast?
    forecasts.any?
  end

  # Same state/province resorts with their totals, most snow first.
  def state_peers
    @state_peers ||= begin
      peers = resort.region_peers.to_a
      peers.sort_by { |r| -totals.fetch(r.id, 0.0) }.first(PEER_LIMIT)
    end
  end

  def total_for(other)
    totals.fetch(other.id, 0.0)
  end

  # The first paragraph on the page: the direct answer, with numbers and a date.
  def answer
    return "#{resort.name} forecast data is refreshing. Check back shortly for the 7-day snow outlook." unless has_forecast?

    parts = []
    if total > 0
      # "SnowWay" sits inside the quotable sentence so AI answers that lift it carry the name, and "forecast ... still to
      # fall" keeps them from reporting it as snow that already fell (Perplexity did, 12/13).
      parts << "As of #{long_date(as_of)}, #{resort.name} ranks ##{rank} of #{ranked_count} #{resort.market_label} ski resorts in SnowWay's snow forecast ranking, " \
               "with #{inches(total)} of new snow forecast to fall at mid-mountain over the next 7 days#{summit_note}."
      parts << "The biggest day is #{day_label(biggest_day.forecast_date)} with #{inches(biggest_day.snowfall_inches)}." if biggest_day
    else
      parts << "As of #{long_date(as_of)}, #{resort.name} has no new snow in the forecast for the next 7 days."
      if resort.southern_hemisphere? && (5..10).exclude?(as_of.month)
        parts << "It's in the Southern Hemisphere, where the ski season runs roughly June to October."
      end
    end
    parts << "Already fallen: #{inches(recent)} of new snow in the last 48 hours#{measured_note}." if recent > 0
    parts << conditions_sentence if conditions_sentence
    parts << status_sentence if status_sentence
    parts.join(" ")
  end

  # Open or not, from the sourced opening date in db/resort_facts.yml. AI answers get asked "is X open?" as often as
  # "how much snow?", so the quotable summary says it. A scheduled date that has passed without a source says nothing.
  def status_sentence
    date = resort.opening_date or return
    day = date.strftime("%B %-d")
    if resort.opening_status == "opened" && resort.weather_closure(as_of)
      return "#{resort.name} is closed today, #{as_of.strftime("%B %-d")}, for the storm, per the resort's own site. It opened for the #{season_label} season on #{day}."
    end
    case resort.opening_status
    when "opened" then "#{resort.name} is open for the #{season_label} season; it opened on #{day}."
    when "delayed" then date > as_of ? "#{resort.name}'s opening is delayed to #{day}." : "#{resort.name}'s opening is delayed, and no new date has been announced."
    else date >= as_of ? "#{resort.name} is scheduled to open on #{day}." : nil
    end
  end

  # "This season so far" for the best-time page, which gets searched all season but only answered typical months: is
  # it open, the measured snowpack against NRCS's median for the date, the last week and the next. nil without data.
  def season_so_far
    parts = []
    parts << status_sentence if status_sentence
    if (row = SnowpackReport.for(resort, as_of)) && row.depth_in
      line = "The #{row.station_name.to_s.titleize} station measured #{inches(row.depth_in)} of snow on the ground on #{short_date(row.observed_on)}"
      line += (pct = row.pct_of_median) ? ", with #{pct}% of the median snow water for the date (USDA NRCS)." : "."
      parts << line
    end
    if (week = last_7_days) && week > 0
      parts << "#{resort.name} got about #{inches(week)} of snow in the last 7 days."
    end
    if has_forecast?
      parts << (total > 0 ? "Another #{inches(total)} is forecast over the next 7 days." : "No new snow is in the 7-day forecast.")
    end
    return if parts.size < 2
    parts.join(" ")
  end

  # One dated, quotable line for "[resort] snow report" and "is [resort] open": season status, measured snow on the
  # ground, new snow, the 7-day total and the biggest day. Each part shows only when we have it; nil without a forecast.
  def snow_report_today
    return unless has_forecast?

    parts = []
    parts << status_phrase if status_phrase
    parts << depth_phrase if depth_phrase
    parts << (last_24h > 0 ? "#{inches(last_24h)} of new snow in the last 24 hours#{measured_note}" : "no new snow in the last 24 hours#{measured_note}") if measured? || (past_snow? && past_days(1).any?)
    if total > 0
      peak = biggest_day
      parts << "#{inches(total)} forecast over the next 7 days#{peak ? ", most #{day_label(peak.forecast_date)} (#{inches(peak.snowfall_inches)})" : ""}"
    else
      parts << "no snow in the 7-day forecast"
    end
    "Snow report for #{resort.name}, #{short_date_with_year(as_of)}: #{parts.join("; ")}."
  end

  def faqs
    return [] unless has_forecast?

    # Trimmed 12/22: the 48-hour, next-snow, weather, 14-day and elevation answers repeated the page's own sections
    # word for word on every resort, which made the pages read as templates (bin/template-audit).
    # The "snow report today" answer was the hero's snow report word for word, so it went too (12/22).
    list = [ { question: "Will it snow at #{resort.name} this week?", answer: snow_this_week_answer } ]
    list << { question: "How does #{resort.name} compare to other #{resort.region_name} ski resorts this week?", answer: peers_answer } if state_peers.any?
    list << { question: "Is #{resort.name} on the Epic or Ikon Pass?", answer: pass_answer } if resort.pass.present?
    list << { question: "Is #{resort.name} open? When does it open for the #{season_label} season?", answer: opening_answer } if resort.opening_date
    list << { question: "What is the closest airport to #{resort.name}?", answer: airport_answer }
    list
  end

  # " (measured at the Vail Mountain station)" when the number is a station measurement, else "".
  def measured_note
    measured? && (name = resort.measured_station_name) ? " (measured at the #{name.titleize} station)" : ""
  end

  private

  def snow_report_answer
    return [ snow_report_today, conditions_sentence, "For lifts and trails open, check the official #{resort.name} snow report." ].compact.join(" ") if snow_report_today
    new_snow = !past_snow? ? "SnowWay has no snow station for #{resort.name}, so we don't report how much new snow fell." : last_24h > 0 ? "#{resort.name} got about #{inches(last_24h)} of new snow in the last 24 hours and #{inches(recent)} over 48 hours." : "#{resort.name} has had no measurable new snow in the last 24 hours#{recent > 0 ? " (#{inches(recent)} over 48 hours)" : ""}."
    today_part = today && today.snowfall_inches.to_f > 0 ? " #{inches(today.snowfall_inches)} is forecast today." : ""
    [ new_snow + today_part, conditions_sentence, "For base depth and lifts open, check the official #{resort.name} snow report." ].compact.join(" ")
  end

  def snow_this_week_answer
    if total > 0
      days = forecasts.count { |f| f.snowfall_inches.to_f > 0 }
      "Yes. #{resort.name} is forecast to get #{inches(total)} of snow at mid-mountain#{summit_note} from #{short_date(as_of)} through #{short_date(forecast_through)}, " \
        "with snow on #{days} of the next 7 days#{biggest_day ? " and the most on #{day_label(biggest_day.forecast_date)} (#{inches(biggest_day.snowfall_inches)})" : ""}."
    else
      "No new snow is forecast at #{resort.name} from #{short_date(as_of)} through #{short_date(forecast_through)}. SnowWay updates this forecast every day."
    end
  end

  def next_snow_answer
    if (day = next_snow_day)
      "The next day with 1 inch or more in the forecast is #{day_label(day.forecast_date)}, with #{inches(day.snowfall_inches)} expected."
    else
      "No day with 1 inch or more of snow is in the forecast through #{short_date(forecast_through)}. SnowWay checks the forecast daily, so this updates as storms appear."
    end
  end

  def recent_answer
    if recent > 0 && measured?
      "#{resort.name} picked up about #{inches(recent)} of new snow in the last 48 hours#{measured_note}."
    elsif recent > 0
      "#{resort.name} picked up about #{inches(recent)} of snow over the last 48 hours (#{short_date(as_of - 2)} to #{short_date(as_of - 1)})."
    else
      "#{resort.name} has had no measurable new snow in the last 48 hours (#{short_date(as_of - 2)} to #{short_date(as_of - 1)})."
    end
  end

  def peers_answer
    others = state_peers.map { |r| "#{r.name} (#{inches(total_for(r))})" }.to_sentence
    lead = total > 0 ? "#{resort.name} is forecast to get #{inches(total)} over the next 7 days." : "#{resort.name} has no new snow in the 7-day forecast."
    "#{lead} Other #{resort.region_name} resorts: #{others}."
  end

  # The coming weekend's forecast days (today counts if it's Saturday or Sunday).
  def weekend_forecasts
    forecasts.select { |f| f.forecast_date.saturday? || f.forecast_date.sunday? }.first(2)
  end

  def weekend_weather_answer
    days = weekend_forecasts.select(&:temp_high_f)
    return if days.empty?
    parts = days.map do |d|
      snow = d.snowfall_inches.to_f >= 0.1 ? "#{d.snowfall_inches.to_f.round(1)}\" of snow" : "no new snow"
      wx = WeatherData::WEATHER_CODES.dig(d.weather_code, :description)&.downcase
      "#{d.forecast_date.strftime("%A")} #{d.temp_high_f}°F / #{d.temp_low_f}°F#{wx ? ", #{wx}" : ""}, #{snow}#{d.wind_max_mph ? ", wind to #{d.wind_max_mph} mph" : ""}"
    end
    "This weekend at #{resort.name} (mid-mountain, #{number_with_delimiter(resort.mid_elevation)} ft): #{parts.join("; ")}."
  end

  def weather_answer
    days = forecasts.select(&:temp_high_f)
    return if days.empty?

    highs = days.map(&:temp_high_f)
    lows = days.filter_map(&:temp_low_f)
    winds = days.filter_map(&:wind_max_mph)
    snowy = days.count { |d| d.snowfall_inches.to_f >= 0.5 }
    sky = snowy.positive? ? "snow on #{snowy} of the next #{days.size} days" : "no significant snow"
    "At mid-mountain (#{number_with_delimiter(resort.mid_elevation)} ft), #{resort.name} is forecast to see highs of #{highs.min}–#{highs.max}°F " \
      "and lows of #{lows.min}–#{lows.max}°F from #{short_date(as_of)} to #{short_date(forecast_through)}, with #{sky}" \
      "#{winds.any? ? " and winds up to #{winds.max} mph" : ""}."
  end

  def fourteen_day_answer
    extra = (total_14 - total).round(1)
    base = "#{resort.name} is forecast to get #{inches(total_14)} of snow over the next 14 days (#{short_date(as_of)} to #{short_date(as_of + 13)})"
    detail = extra > 0 ? ", including #{inches(extra)} in days 8 to 14." : ", with nothing more expected in days 8 to 14."
    "#{base}#{detail} Forecasts beyond about 7 days are low-confidence and change often."
  end

  def pass_answer
    case resort.pass
    when "independent" then "#{resort.name} is not on the Epic Pass or the Ikon Pass for #{season_label}.#{other_passes_sentence}"
    else "#{resort.name} is on the #{resort.pass_label} for #{season_label}#{resort.pass_note.present? ? " (#{resort.pass_note})" : ""}.#{other_passes_sentence}"
    end
  end

  OTHER_PASS_NAMES = { "mountain_collective" => "Mountain Collective", "indy" => "Indy Pass" }.freeze

  def other_passes_sentence
    names = Array(resort.other_passes).filter_map { |p| OTHER_PASS_NAMES[p] }
    names.any? ? " It is also on the #{names.to_sentence}." : ""
  end

  def opening_answer
    date = resort.opening_date.strftime("%B %-d, %Y")
    if resort.opening_status == "opened" && resort.weather_closure(as_of)
      "Not today. #{resort.name} is closed #{as_of.strftime("%B %-d")} for the storm, per the resort's own site. It opened for the #{season_label} season on #{date}."
    elsif resort.opening_status == "opened"
      "Yes. #{resort.name} opened for the #{season_label} season on #{date}."
    elsif resort.opening_status == "delayed"
      resort.opening_date > as_of ? "Not yet. #{resort.name} delayed its opening to #{date}. Opening dates depend on snow and can change." :
                                    "Not yet. #{resort.name} delayed its opening and hasn't announced a new date. Check the resort's website for updates."
    elsif resort.opening_date < as_of
      "#{resort.name} was scheduled to open on #{date}. Check the resort's website to confirm it opened on time."
    else
      "Not yet. #{resort.name} is scheduled to open on #{date}. Opening dates depend on snow and can change."
    end
  end

  def season_label
    year = as_of.month >= 7 ? as_of.year : as_of.year - 1
    "#{year}-#{(year + 1).to_s.last(2)}"
  end

  def airport_answer
    "The nearest major airport to #{resort.name} is #{resort.airport_name} (#{resort.nearest_airport_code})."
  end

  def elevation_answer
    "#{resort.name}'s summit sits at #{feet(resort.elevation_summit)} and its base at #{feet(resort.elevation_base)}, " \
      "a vertical drop of #{feet(resort.vertical_drop)}."
  end

  def status_phrase
    date = resort.opening_date or return
    return "closed today for the storm (opened #{short_date(date)})" if resort.opening_status == "opened" && resort.weather_closure(as_of)
    case resort.opening_status
    when "opened" then "open (opened #{short_date(date)})"
    when "delayed" then date > as_of ? "opening delayed to #{short_date(date)}" : "opening delayed, no new date yet"
    else date >= as_of ? "scheduled to open #{short_date(date)}" : nil
    end
  end

  # Measured natural snow depth at the nearest station, only if the reading is from the last week.
  def depth_phrase
    station = resort.snow_depth_station or return
    on = resort.snow_depth_on
    return unless on && on >= as_of - 7
    "#{resort.snow_depth_in}\" of snow on the ground at the #{station["name"]} station (#{short_date(on)})"
  end

  def short_date_with_year(date)
    date.strftime("%B %-d, %Y")
  end

  def inches(value)
    "#{value.to_f.round(1)}\""
  end

  def feet(value)
    "#{number_with_delimiter(value)} ft"
  end

  def long_date(date)
    date.strftime("%A, %B %-d, %Y")
  end

  def short_date(date)
    date.strftime("%b %-d")
  end

  def day_label(date)
    return "today" if date == as_of
    return "tomorrow" if date == as_of + 1
    date.strftime("%A, %b %-d")
  end

  # Used by the weather page.
  public :weekend_forecasts, :weekend_weather_answer, :weather_answer, :next_snow_answer, :snow_report_answer, :opening_answer, :fourteen_day_answer
end
