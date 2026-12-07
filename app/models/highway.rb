# Highway road-conditions pages (db/highways.yml), at /<slug>-road-conditions. Each lists the SnowPlace pages along the
# highway with their 7-day snow forecast and webcams; live closures and chain rules link out to each state's DOT.
class Highway
  FILE = Rails.root.join("db/highways.yml")
  Stop = Data.define(:place, :note)

  attr_reader :slug, :data

  def self.data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? (YAML.load_file(FILE) || {}) : {}
  end

  def self.all = data.map { |slug, d| new(slug, d) }
  def self.slugs = data.keys
  def self.find(slug) = all.find { |h| h.slug == slug } || raise(ActiveRecord::RecordNotFound)
  def self.for_place(place) = all.select { |h| h.stops.any? { |s| s.place.slug == place.slug } }

  def initialize(slug, data)
    @slug, @data = slug, data
  end

  def path = "/#{slug}-road-conditions"
  def name = data["name"]
  def title_name = data["title_name"] || name
  def description = data["description"]
  def facts = Array(data["facts"])
  def states = Array(data["states"])
  def sources = Array(data["sources"])

  def stops
    @stops ||= begin
      places = SnowPlace.all.index_by(&:slug)
      Array(data["places"]).filter_map { |p| (pl = places[p["slug"]]) && Stop.new(place: pl, note: p["note"]) }
    end
  end
end
