# "Ski forecast this weekend": forecast snow Friday through Sunday at every North American resort.
# Monday to Thursday it covers the coming weekend; Friday to Sunday it covers the current one (days already past
# use the forecast stored for that day). Powers /ski-forecast-this-weekend.
class WeekendForecast
  # Regional versions at /<slug>-ski-forecast-this-weekend: [name, region page slug, rule]. AI tools fan a
  # "where should I ski this weekend" question out into regional searches like these.
  REGIONS = {
    "colorado" => [ "Colorado", "colorado", ->(r) { r.state_province == "Colorado" } ],
    "utah" => [ "Utah", "utah", ->(r) { r.state_province == "Utah" } ],
    "lake-tahoe" => [ "Lake Tahoe", "lake-tahoe", Region::GROUPS.fetch("Lake Tahoe") ],
    "new-england" => [ "New England", "new-england", Region::GROUPS.fetch("New England") ],
    "pacific-northwest" => [ "the Pacific Northwest", "washington", ->(r) { %w[Washington Oregon].include?(r.state_province) } ]
  }.freeze

  PASSES = { "Epic" => :on_epic?, "Ikon" => :on_ikon?, "Indy" => ->(r) { r.on_pass?("indy") } }.freeze

  attr_reader :today, :days, :region

  # The weekend page for a /ski-resorts/<slug> page, if there is one.
  def self.for_region_page(slug) = REGIONS.find { |_, v| v[1] == slug }&.first || ("pacific-northwest" if slug == "oregon")

  def initialize(today = Date.current, region: nil)
    @today = today
    @region = region if REGIONS.key?(region)
    # Monday to Thursday: the coming weekend. Friday and Saturday: this one. Sunday: next weekend, because by Sunday
    # "this weekend" searches (and AI answers, checked 12/13) mean the next one, and only one day of this one is left.
    friday = case today.wday
             when 1..4 then today + (5 - today.wday)
             when 0 then today + 5
             else today - (today.wday - 5)
             end
    @days = (friday..(friday + 2)).to_a
  end

  def range = days.first..days.last
  def label = "#{days.first.strftime("%b %-d")}-#{days.last.month == days.first.month ? days.last.day : days.last.strftime("%b %-d")}"
  def resorts = @resorts ||= Resort.north_america.to_a.then { |list| region ? list.select(&REGIONS[region][2]) : list }
  def place = region ? REGIONS[region][0] : "North America"
  def place_adj = place.delete_prefix("the ") # "Pacific Northwest ski resorts"
  def region_page = region && REGIONS[region][1]
  def path = region ? "/#{region}-ski-forecast-this-weekend" : "/ski-forecast-this-weekend"
  def regional? = region.present?

  # { resort_id => { date => inches } }
  def daily
    @daily ||= SnowForecast.where(forecast_date: range, resort_id: resorts.map(&:id))
      .pluck(:resort_id, :forecast_date, :snowfall_inches)
      .each_with_object(Hash.new { |h, k| h[k] = {} }) { |(id, d, v), h| h[id][d] = v.to_f.round(1) }
  end

  def totals = @totals ||= daily.transform_values { |by_day| by_day.values.sum.round(1) }
  def total(resort) = totals.fetch(resort.id, 0.0)
  def on(resort, date) = daily.dig(resort.id, date) || 0.0

  def ranked = @ranked ||= resorts.sort_by { |r| [ -total(r), r.name ] }
  def snowing = ranked.select { |r| total(r) > 0 }
  def top = ranked.first&.then { |r| r if total(r) > 0 }

  def pass_leaders
    PASSES.filter_map do |name, test|
      rs = ranked.select { |r| test.is_a?(Proc) ? test.call(r) : r.public_send(test) }.select { |r| total(r) > 0 }
      [ name, rs.first(3) ] if rs.any?
    end
  end

  def state_leaders
    resorts.group_by(&:state_province)
      .map { |state, rs| [ state, rs.max_by { |r| [ total(r), r.name ] } ] }
      .select { |_, r| total(r) > 0 }
      .sort_by { |state, r| [ -total(r), state ] }
  end

  def answer(date_label = today.strftime("%B %-d, %Y"))
    where = regional? ? "#{place_adj} ski resort" : "North American ski resort"
    return "As of #{date_label}, no #{where} SnowWay tracks has snow in the forecast for this weekend (#{label}). Check back: the forecast updates every 6 hours." unless top
    runners = ranked[1..2].select { |r| total(r) > 0 }
    "As of #{date_label}, #{top.name} in #{top.state_province} leads SnowWay's #{regional? ? "#{place} " : ""}weekend ski forecast with #{fmt(total(top))} of snow expected Friday through Sunday (#{label})" \
      "#{runners.any? ? ", followed by #{runners.map { |r| "#{r.name} (#{fmt(total(r))})" }.to_sentence}" : ""}. " \
      "#{snowing.size} of #{resorts.size} #{regional? ? "#{place_adj} resorts SnowWay tracks" : "North American resorts"} #{snowing.size == 1 ? "has" : "have"} snow in the weekend forecast."
  end

  def fmt(v) = "#{v.round(1).to_s.delete_suffix(".0")} inches".sub(/\A1 inches/, "1 inch")

  def updated_at = SnowForecast.maximum(:created_at)
end
