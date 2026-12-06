# "Closest ski resort to Dallas / Texas / Florida" pages: real driving times (db/closest_resorts.yml, OSRM) from the
# cities in db/closest_origins.yml to the nearest US resorts SnowWay tracks.
class ClosestResorts
  ORIGINS = Rails.root.join("db/closest_origins.yml")
  TIMES = Rails.root.join("db/closest_resorts.yml")
  Stop = Data.define(:resort, :minutes, :miles, :from)

  attr_reader :slug, :name, :state, :cities, :near

  def self.origins = @origins ||= YAML.load_file(ORIGINS)
  def self.times = @times ||= (YAML.load_file(TIMES)["cities"] || {})
  def self.source = YAML.load_file(TIMES)["source"]

  def self.all
    origins["states"].map { |slug, s| new(slug, s["name"], s["name"], s["cities"]) } +
      origins["cities"].map { |slug, c| new(slug, c["name"], c["state"], [ slug ], near: c["near"]) }
  end

  def self.find(slug) = all.find { |p| p.slug == slug } || raise(ActiveRecord::RecordNotFound)

  def initialize(slug, name, state, cities, near: false)
    @slug, @name, @state, @cities, @near = slug, name, state, cities, !!near
  end

  # Big ski cities ("ski resorts near Denver") get a list page at /ski-resorts-near-<city>.
  def near? = near

  def state? = cities.size > 1
  def path = near? ? "/ski-resorts-near-#{slug}" : "/closest-ski-resort-to-#{slug}"

  # A near: city that already has a ski hub page (/ski-resorts-near/denver, older and ranking) redirects there, so the
  # two pages don't compete for the same search (12/5). Only Chicago and Phoenix keep their own near page.
  def self.hub_slugs
    key = [ Resort.count, Resort.maximum(:updated_at) ] # hub pages depend on the resort data, so recompute when it changes
    @hub_slugs = nil unless @hub_key == key
    @hub_key = key
    @hub_slugs ||= SkiHub.all.map(&:slug)
  end
  def hub_slug = (slug if near? && self.class.hub_slugs.include?(slug))
  def link_path = hub_slug ? "/ski-resorts-near/#{hub_slug}" : path

  # Resorts within this many minutes count as "near" in the answer.
  NEAR_MINUTES = 150
  def within(minutes = NEAR_MINUTES) = stops.select { |s| s.minutes <= minutes }
  def city_name(c) = self.class.origins["cities"].dig(c, "name")

  # Nearest resorts by drive time. For a state, each resort keeps its shortest drive from any of the state's cities.
  def stops(limit = near? ? 12 : 8)
    @stops ||= begin
      rows = cities.flat_map { |c| (self.class.times[c] || {}).map { |r, v| [ r, v["minutes"], v["miles"], c ] } }
      best = rows.group_by(&:first).map { |_, list| list.min_by { |x| x[1] } }.sort_by { |x| x[1] }
      resorts = Resort.where(slug: best.map(&:first)).index_by(&:slug)
      best.filter_map { |r, min, mi, c| resorts[r] && Stop.new(resorts[r], min, mi, city_name(c)) }
    end.first(limit)
  end

  def nearest = stops.first
  def others = self.class.all.reject { |p| p.slug == slug }

  def self.duration(min) = min >= 60 ? "#{min / 60} hr #{min % 60} min" : "#{min} min"
end
