# "When does it snow in <state>?" data study: when snow falls at a state's ski areas, month by month, from 10 seasons
# of USDA SNOTEL measurements. Two measures per month: how often it snows (share of days with about an inch or more of
# new snow, db/station_odds.yml) and how much (new-snow water, db/station_monthly_snow.yml from
# bin/rails resorts:station_monthly_snow). Uses the same resorts and stations as StateBestTime. Stations shared by two
# resorts count once in the state averages.
class SnowTiming
  FILE = Rails.root.join("db/station_monthly_snow.yml")
  MONTHS = [ 11, 12, 1, 2, 3, 4, 5 ].freeze
  DAYS = { 11 => 30, 12 => 31, 1 => 31, 2 => 28, 3 => 31, 4 => 30, 5 => 31 }.freeze
  PUBLISHED = [ "Colorado", "Lake Tahoe", "Utah", "Washington" ].freeze # add a state or area once its page has been reviewed (docs/growth/data-studies.md)
  # Areas that cross state lines use the resort list of the matching Region group instead of a state.
  AREAS = [ "Lake Tahoe" ].freeze
  MIN_RESORTS = 5

  attr_reader :name, :resorts

  def self.data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? YAML.load_file(FILE) : { "resorts" => {} }
  end

  def self.water(resort) = data.dig("resorts", resort.slug, "water_in")

  def self.all
    @all = nil if Rails.env.development?
    @all ||= PUBLISHED.filter_map do |state|
      candidates = AREAS.include?(state) ? Resort.all.select(&Region::GROUPS.fetch(state)) : StateBestTime.for_state(state)&.resorts
      next unless candidates
      rs = candidates.select { |r| water(r) && MONTHS.all? { |m| water(r)[m] && PowderOdds.measured(r)&.dig(m) } }
      new(state, rs) if rs.size >= MIN_RESORTS
    end
  end

  def self.slugs = all.map(&:slug)
  def self.find(slug) = all.find { |s| s.slug == slug } || raise(ActiveRecord::RecordNotFound)
  def self.for_state(name) = all.find { |s| s.name == name }

  def initialize(name, resorts)
    @name = name
    @resorts = resorts.sort_by(&:name)
  end

  def slug = name.parameterize
  def to_param = slug
  def path = "/when-does-it-snow-in-#{slug}"
  def month_name(m) = Date::MONTHNAMES[m]
  def area? = AREAS.include?(name)
  def state_best_time = area? ? nil : StateBestTime.for_state(name)

  # The region page that ranks this week's snow: the group page for an area, the state page otherwise.
  def hub = area? ? slug : resorts.first.region_slug

  # One resort per SNOTEL station, so a shared station isn't counted twice.
  def stations = @stations ||= resorts.uniq { |r| PowderOdds.station(r)&.dig("triplet") || r.slug }

  # Average share of days with new snow, per month (percent).
  def odds = @odds ||= MONTHS.to_h { |m| [ m, (stations.sum { |r| PowderOdds.measured(r)[m].to_i } / stations.size.to_f).round ] }

  # Average new-snow water per month (inches of water).
  def water = @water ||= MONTHS.to_h { |m| [ m, (stations.sum { |r| self.class.water(r)[m].to_f } / stations.size).round(1) ] }

  def season_water = water.values.sum.round(1)

  # Share of the November-May new snow that falls in each month (percent).
  def share = @share ||= MONTHS.to_h { |m| [ m, (water[m] * 100 / season_water).round ] }

  # Resorts whose station is counted under another resort's name, e.g. "Boreal and Sugar Bowl share one station".
  def shared_note
    groups = resorts.group_by { |r| PowderOdds.station(r)&.dig("triplet") || r.slug }.values.select { |g| g.size > 1 }
    groups.map { |g| "#{g.map(&:name).sort.to_sentence} share one station" }.join("; ").presence
  end

  def pct_range(list) = list.min == list.max ? "#{list.min}%" : "#{list.min}-#{list.max}%"

  def snow_days(m, pct = odds[m]) = (pct / 100.0 * DAYS[m]).round

  def snowiest_month = MONTHS.max_by { |m| [ water[m], odds[m] ] }
  def most_often_month = MONTHS.max_by { |m| [ odds[m], water[m] ] }
  def least_snowy_month = MONTHS.min_by { |m| water[m] }

  # Midwinter months whose snow frequency is within 5 points of the top: "December through March".
  def core_months = MONTHS.select { |m| odds[m] >= odds[most_often_month] - 5 }

  # "6 USDA snow stations at 9 Utah ski resorts" when resorts share stations, else "13 Colorado ski resorts with USDA snow stations".
  def measured_at
    return "#{stations.size} #{name} ski resorts with USDA snow stations" if stations.size == resorts.size
    "#{stations.size} USDA snow stations at #{resorts.size} #{name} ski resorts"
  end

  def elevations = stations.filter_map { |r| PowderOdds.station(r)&.dig("elev") }

  # [[resort, snowiest month, water that month, season water, odds that month], ...] most season water first.
  def resort_rows
    resorts.map do |r|
      w = self.class.water(r).slice(*MONTHS)
      m = MONTHS.max_by { |mm| [ w[mm].to_f, PowderOdds.measured(r)[mm].to_i ] }
      [ r, m, w[m].to_f, w.values.sum.round(1), PowderOdds.measured(r)[m].to_i ]
    end.sort_by { |r, _, _, total, _| [ -total, r.name ] }
  end

  def months_range(list)
    return month_name(list.first) if list.size == 1
    return "#{month_name(list.first)} and #{month_name(list.last)}" if list.size == 2
    "#{month_name(list.first)} through #{month_name(list.last)}"
  end

  def answer
    s, core = snowiest_month, core_months
    "At #{name} ski areas, snow falls in every month from November through May, and #{month_name(s)} is the snowiest month. " \
      "Across #{measured_at}, #{month_name(s)} brings #{share[s]}% of the season's new snow " \
      "and new snow on #{odds[s]}% of days. #{core_sentence} November starts at #{odds[11]}% and May still sees new snow on #{odds[5]}% of days."
  end

  # Several midwinter months at about the same frequency, or (when one month stands out) the December-March total.
  def core_sentence
    core = core_months
    if core.size > 1
      "#{months_range(core)} each get new snow on about #{pct_range(core.map { |m| odds[m] })} of days."
    else
      "December through March bring #{[ 12, 1, 2, 3 ].sum { |m| share[m] }}% of the season's new snow, with new snow on #{pct_range([ 12, 1, 2, 3 ].map { |m| odds[m] })} of days."
    end
  end

  def faqs
    s, often = snowiest_month, most_often_month
    top, top_m, top_w, top_total, _ = resort_rows.first
    # Resorts that share the top station tie: name them together.
    tied = resort_rows.select { |row| row[3] == top_total }.map(&:first)
    top_names = tied.size > 1 ? "#{tied.map(&:name).to_sentence}, by measured snow (they share one USDA snow station). That station" : "#{top.name}, by measured snow. Its USDA snow station"
    [
      { question: "When does it snow in #{name}?", answer: answer },
      { question: "What is the snowiest month in #{name}?",
        answer: "#{month_name(s)}, in the mountains. Measured at #{measured_at}, #{month_name(s)} averages #{water[s]} inches of new-snow water, #{share[s]}% of the November-May total#{often == s ? ", and it also has the most days with new snow (#{odds[s]}%)" : ". #{month_name(often)} has slightly more days with new snow (#{odds[often]}% vs #{odds[s]}%)"}." },
      { question: "Does it snow in #{name} in April and May?",
        answer: spring_answer },
      { question: "When does it start snowing in #{name}'s mountains?",
        answer: "By November, snow is regular: #{name} ski-area stations get new snow on #{odds[11]}% of November days, about #{snow_days(11)} days, compared with #{odds[often]}% in #{month_name(often)}. Early-season terrain can be limited, so check opening dates before a November trip." },
      { question: "Which #{name} ski resort gets the most snow?",
        answer: "#{top_names} averages #{top_total} inches of new-snow water from November to May, the most of the #{resorts.size} #{name} resorts measured. #{tied.size > 1 ? "The snowiest month there" : "Its snowiest month"} is #{month_name(top_m)}, with #{top_w.round(1)} inches of water." }
    ]
  end

  # May snow is rare in some places (Washington: 3% of days), so the answer says so instead of a flat "yes".
  def spring_answer
    nums = "#{name} ski-area stations get new snow on #{odds[4]}% of April days and #{odds[5]}% of May days on average. April brings #{share[4]}% of the season's new snow and May #{share[5]}%."
    odds[5] < 5 ? "April, yes. May, rarely. #{nums}" : "Yes, at high elevation. #{nums}"
  end

  def updated_on = Date.parse(self.class.data["generated_on"].to_s) rescue Date.current
end
