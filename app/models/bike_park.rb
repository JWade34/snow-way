# Lift-served (and shuttle-served) mountain bike parks, from db/bike_parks.yml. Most sit at a ski resort Snow Way
# already tracks (`resort:`); dedicated parks like Highland or Thunder Mountain stand alone with their own coordinates.
# Every fact comes from the park's own pages, read on `checked_on`, for the season in `season_year`. Unknowns stay nil.
class BikePark
  FILE = Rails.root.join("db/bike_parks.yml")
  LEVELS = { "green" => "Beginner", "blue" => "Intermediate", "black" => "Advanced", "double_black" => "Expert / pro" }.freeze
  REGIONS = {
    "Rockies" => %w[Colorado Utah Idaho Montana Wyoming New\ Mexico Arizona Nevada],
    "West Coast and Alaska" => %w[California Oregon Washington Alaska],
    "Northeast" => %w[Vermont New\ Hampshire Maine Massachusetts New\ York New\ Jersey Pennsylvania],
    "Southeast and Midwest" => %w[West\ Virginia Virginia North\ Carolina Tennessee Minnesota Michigan Wisconsin Ohio Indiana],
    "Canada" => %w[British\ Columbia Alberta Ontario Quebec]
  }.freeze
  STATE_PAGE_MIN = 2 # a "bike parks in <state>" page needs at least this many parks

  attr_reader :slug, :data

  def self.data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? (YAML.load_file(FILE, permitted_classes: [ Date ]) || {}) : {}
  end

  def self.all
    @all = nil if Rails.env.development?
    @all ||= data.filter_map { |slug, d| new(slug, d) if d.is_a?(Hash) && d["status"] == "open" }
                 .sort_by { |p| [ -p.search_volume, p.name ] }
  end

  def self.find(slug) = all.find { |p| p.slug == slug } || raise(ActiveRecord::RecordNotFound)
  def self.for_resort(resort) = all.find { |p| p.resort_slug == resort.slug }
  def self.slugs = all.map(&:slug)

  def self.states
    all.group_by(&:state).select { |_, list| list.size >= STATE_PAGE_MIN }.sort_by { |s, list| [ -list.size, s ] }.to_h
  end

  # Top parks by a published number (:trail_count, :vertical_ft or :trail_miles), optionally US only.
  def self.biggest(by, limit = 5, us_only: false)
    (us_only ? all.reject(&:canada?) : all).select { |p| p.public_send(by) }.sort_by { |p| -p.public_send(by).to_f }.first(limit)
  end

  def self.most_searched(list = all) = list.select { |p| p.search_volume.positive? }.max_by(&:search_volume)

  def self.state_slug(state) = state.parameterize
  def self.find_state(slug) = states.find { |s, _| state_slug(s) == slug } || raise(ActiveRecord::RecordNotFound)

  def self.by_region
    REGIONS.map { |region, states| [ region, all.select { |p| states.include?(p.state) }.sort_by { |p| [ p.state, p.name ] } ] }
           .reject { |_, list| list.empty? }
  end

  # The checked_on date across the file, for "updated" lines.
  def self.checked_on = all.filter_map(&:checked_on).max || Date.current

  # Check-in for lodging links: the next mid-July Friday, peak bike park season (3 nights).
  def self.summer_checkin(today = Date.current)
    july = Date.new(today.year, 7, 10)
    july = Date.new(today.year + 1, 7, 10) if today > july - 7
    july + ((5 - july.wday) % 7)
  end

  def initialize(slug, data)
    @slug, @data = slug, data
  end

  def to_param = slug
  def path = "/bike-parks/#{slug}"
  def name = data["name"]
  def short_name = name.sub(/\A(The\s+)?Bike\s+Park\s+at\s+/i, "").sub(/\s+(Resort\s+)?Bike\s+Park\z/i, "").sub(/\s+Resort\z/, "").presence || name
  def resort_slug = data["resort"]
  def resort = resort_slug && Resort.find_by(slug: resort_slug) # not memoized: parks are cached for the process, records are not
  def town = data["town"]
  def state = data["state"]
  def state_province = state
  def country = data["country"]
  def canada? = country == "Canada"
  def place = [ town, state ].compact.uniq.join(", ")
  def website = data["website"]
  def checked_on = data["checked_on"].presence && Date.parse(data["checked_on"].to_s)
  def season_year = data["season_year"]
  def search_volume = data["search_volume"].to_i
  def latitude = (data["latitude"] || resort&.latitude).to_f
  def longitude = (data["longitude"] || resort&.longitude).to_f
  def nearest_airport_code = data["airport"] || resort&.nearest_airport_code
  def region = REGIONS.find { |_, states| states.include?(state) }&.first

  %w[season trails lift_ticket season_pass rentals lessons].each do |key|
    define_method(key) { data[key].is_a?(Hash) ? data[key] : {} }
  end
  %w[hours lifts vertical_ft ebikes beginner kids gear_rules pass_note notes].each { |key| define_method(key) { data[key].presence } }
  def signature_trails = Array(data["signature_trails"]).select { |t| t.is_a?(Hash) && t["name"].present? }
  def sources = Array(data["sources"]).compact_blank.uniq

  def trail_count = trails["total"].presence&.to_i
  def trail_miles = trails["miles"].presence&.to_f
  def level_counts = LEVELS.keys.to_h { |k| [ k, trails[k].presence&.to_i ] }.compact
  def beginner_friendly? = level_counts["green"].to_i.positive? || beginner.present?

  def day_price = lift_ticket["adult_day"].presence&.to_f
  def currency = lift_ticket["currency"].presence || (canada? ? "CAD" : "USD")
  def money(amount, cur = currency) = amount && "#{cur == "CAD" ? "C$" : "$"}#{amount % 1 == 0 ? amount.to_i : format("%.2f", amount)}"
  def day_price_text = money(day_price)
  def pass_price_text = money(season_pass["adult"].presence&.to_f, season_pass["currency"].presence || currency)

  def opens = parse_date(season["opens"])
  def closes = parse_date(season["closes"])
  def season_text
    return season["note"].presence if !opens && !closes
    [ opens&.strftime("%B %-d"), closes&.strftime("%B %-d") ].compact.join(" to ") + (season_year ? ", #{season_year}" : "")
  end

  def date_range = [ opens&.strftime("%B %-d"), closes&.strftime("%B %-d") ].compact.join(" to ")
  def access = data["access"].presence || "lift" # "lift" or "shuttle"

  def paused = data["paused"].presence

  # Pages with fewer than 2 core facts stay out of search (noindex, not in the sitemap) until the park posts more.
  def fact_count = [ trail_count, day_price, opens, lifts, vertical_ft, level_counts.presence, rentals["price_note"].presence, trail_miles ].compact.size
  def thin? = fact_count < 2 && !paused # a paused park still answers "is it open?"

  def open_on?(date) = opens && closes && date.between?(opens, closes)

  def title = "#{name} Guide: Lift Tickets, Trails, Rentals and Season Dates"

  # The 40-to-60-word answer at the top of the page (AEO): what it is, how big, what it costs, when it's open.
  def summary
    bits = [ "#{name} is a #{access}-served mountain bike park#{" at #{resort.name}" if resort && !name.include?(resort.name.split.first)} in #{place}." ]
    size = [ ("#{trail_count} trails" if trail_count), ("#{trail_miles.round} miles of trail" if trail_miles), ("#{vertical_ft.to_i.to_fs(:delimited)} feet of vertical" if vertical_ft) ].compact
    bits << "It has #{size.to_sentence}." if size.any?
    bits << "Bikes ride #{lifts} #{lifts.to_i == 1 ? "lift" : "lifts"}." if lifts && access == "lift"
    bits << "An adult day #{access == "shuttle" ? "shuttle pass" : "ticket"} was #{day_price_text} in #{season_year}." if day_price
    bits << "The #{season_year} season ran #{date_range}." if opens && closes
    bits.join(" ")
  end

  def nearby(limit = 4)
    self.class.all.reject { |p| p.slug == slug }.sort_by { |p| distance_to(p) }.first(limit)
  end

  def distance_to(other)
    rad = Math::PI / 180
    a = Math.sin((other.latitude - latitude) * rad / 2)**2 + Math.cos(latitude * rad) * Math.cos(other.latitude * rad) * Math.sin((other.longitude - longitude) * rad / 2)**2
    (3958.8 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))).round
  end

  # Compact row for the near-me finder (client side) and the hub table.
  def to_finder
    { s: slug, n: name, r: place, la: latitude.round(3), lo: longitude.round(3), t: ("#{trail_count} trails" if trail_count), p: day_price_text }.compact
  end

  private

  def parse_date(value)
    value.present? ? Date.parse(value.to_s) : nil
  rescue Date::Error
    nil
  end
end
