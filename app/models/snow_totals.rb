# Measured new snow by resort for the last 12, 24 and 48 hours (MeasuredSnow, hourly SNOTEL), for /snow-totals and
# /<region>-snow-totals. "Snow totals" is what people search during and after a storm (201,000 US searches in January
# 2026), and what reporters write up. Only fresh station readings count; resorts without an approved station aren't
# ranked, and the page says so.
class SnowTotals
  REGIONS = WeekendForecast::REGIONS.slice("colorado", "utah", "lake-tahoe", "pacific-northwest").freeze

  attr_reader :region

  def initialize(region: nil, now: Time.current)
    @region = region if REGIONS.key?(region)
    @now = now
  end

  def place = region ? REGIONS[region][0] : "the West"
  def place_adj = place.delete_prefix("the ")
  def region_page = region && REGIONS[region][1]
  def path = region ? "/#{region}-snow-totals" : "/snow-totals"
  def regional? = region.present?

  def resorts = @resorts ||= Resort.north_america.to_a.then { |list| region ? list.select(&REGIONS[region][2]) : list }

  # Resorts with a fresh measurement, most new snow first (24 hours, then 48, then name).
  def ranked
    @ranked ||= resorts.select { |r| r.measured_fresh?(@now) && r.measured_24h_in }
      .sort_by { |r| [ -r.measured_24h_in.to_f, -r.measured_48h_in.to_f, r.name ] }
  end

  def unmeasured = resorts - ranked
  def snowed = ranked.select { |r| r.measured_24h_in.to_f >= 1 }
  def updated_at = ranked.map(&:measured_at).max

  def fmt(v) = "#{v.to_f.round}\""

  def updated_label
    updated_at&.in_time_zone("America/Denver")&.strftime("%B %-d, %Y at %-l %p MT")
  end

  # The quotable first paragraph.
  def answer
    return "No station near a #{place_adj} ski resort has reported in the last few hours. SnowWay checks every hour." if ranked.empty?
    when_text = updated_label ? "As of #{updated_label}" : "Right now"
    if snowed.empty?
      most48 = ranked.max_by { |r| r.measured_48h_in.to_f }
      tail = most48 && most48.measured_48h_in.to_f >= 1 ? " The most in the last 48 hours: #{most48.name}, #{fmt(most48.measured_48h_in)}." : ""
      return "#{when_text}, no #{place_adj} ski resort we measure has had an inch or more of new snow in the last 24 hours (#{ranked.size} resorts with stations).#{tail}"
    end
    top = snowed.first
    rest = snowed.drop(1).first(4).map { |r| "#{r.name} (#{fmt(r.measured_24h_in)})" }
    "#{when_text}, #{top.name} has the most new snow in #{place} in the last 24 hours: #{fmt(top.measured_24h_in)}, measured at its mountain weather station" \
      "#{rest.any? ? ". Next: #{rest.to_sentence}" : ""}. #{snowed.size} of #{ranked.size} measured resorts picked up an inch or more."
  end

  def faqs
    list = [ { question: "Which #{place_adj} ski resort got the most snow in the last 24 hours?", answer: answer } ]
    if (top48 = ranked.max_by { |r| r.measured_48h_in.to_f }) && top48.measured_48h_in.to_f >= 1
      list << { question: "Which #{place_adj} ski resort got the most snow in the last 48 hours?",
                answer: "#{top48.name}, with #{fmt(top48.measured_48h_in)} of new snow in the last 48 hours at its station (as of #{updated_label})." }
    end
    list << { question: "Why is my resort missing?",
              answer: "It has no station we trust yet (#{unmeasured.size} #{place_adj} resorts). Its resort page still shows the model estimate." }
    list
  end
end
