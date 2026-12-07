# "Snowmobile rentals in <town>" pages, from db/snowmobile_rentals.yml. Every operator is a real business with its own
# site; prices only as listed (with what they include), rules from state agencies or statutes. research_notes is never shown.
class SnowmobileTown
  FILE = Rails.root.join("db/snowmobile_rentals.yml")

  attr_reader :slug, :data

  def self.data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? (YAML.load_file(FILE) || {}) : {}
  end

  def self.all = data.map { |slug, d| new(slug, d) }.select { |t| t.operators.any? }.sort_by(&:name)
  def self.find(slug) = all.find { |t| t.slug == slug } || raise(ActiveRecord::RecordNotFound)
  def self.for_resort(resort) = all.select { |t| t.resort_slugs.include?(resort.slug) }
  def self.checked_on = all.filter_map(&:checked_on).max || Date.current

  # Listed full-day prices (USD) across every town, for the "how much does it cost" answer.
  def self.day_prices = all.flat_map(&:day_offers).sort_by { |o| o["price_from_usd"].to_f }

  def initialize(slug, data)
    @slug, @data = slug, data
  end

  def to_param = slug
  def path = "/snowmobile-rentals/#{slug}"
  def name = data["name"]
  def state = data["state"]
  def place = [ name, state ].compact.join(", ")
  def latitude = data["latitude"].to_f
  def longitude = data["longitude"].to_f
  def checked_on = data["checked_on"].presence && Date.parse(data["checked_on"].to_s)
  %w[why season license_rule license_source trail_pass trail_pass_source tour_query].each { |k| define_method(k) { data[k].presence } }
  def sources = Array(data["sources"]).compact_blank.uniq
  def resort_slugs = Array(data["resorts"])
  def resorts = @resorts ||= Resort.where(slug: resort_slugs).index_by(&:slug).values_at(*resort_slugs).compact

  def operators = Array(data["operators"]).select { |o| o.is_a?(Hash) && o["name"].present? && o["url"].present? }
  def rentals = operators.select { |o| %w[rental both].include?(o["kind"]) }
  # A town whose operators only run guided trips can opt in with a `heading` (Valdez, at the operator's request 12/6):
  # its title, H1 and FAQs then talk about tours, not rentals. Other towns keep the rental wording they rank for.
  def tours_only? = rentals.empty? && data["heading"].present?
  def heading = tours_only? ? data["heading"] : "Snowmobile rentals"
  def day_offers = operators.select { |o| o["per"] == "day" && o["price_from_usd"].to_f.positive? }.map { |o| o.merge("town" => name) }
  # Cheapest listed full day in this town, in USD, or in CAD for Canadian operators.
  def cheapest_day
    day_offers.min_by { |o| o["price_from_usd"].to_f } ||
      operators.select { |o| o["per"] == "day" && o["price_from_cad"].to_f.positive? }.min_by { |o| o["price_from_cad"].to_f }
  end
  def price_text(o) = o["price_from_usd"].to_f.positive? ? "$#{money(o["price_from_usd"])}" : "C$#{money(o["price_from_cad"])}"
  def min_ages = operators.filter_map { |o| o["min_age_driver"].presence&.to_i }

  # Too little to stand on its own in search: one operator and no listed price.
  def thin? = operators.size < 2 && cheapest_day.nil?

  def summary
    kinds = rentals.any? ? "snowmobile rental and tour" : "guided snowmobile tour"
    bits = [ "#{operators.size} #{kinds} #{operators.size == 1 ? "company operates" : "companies operate"} in and around #{place}." ]
    if (c = cheapest_day)
      bits << "The lowest listed full-day rate is #{price_text(c)} (#{c["name"]})."
    end
    bits << why if why
    bits << "Season: #{season.sub(/\.\z/, "")}." if season
    bits.join(" ")
  end

  def money(v) = v.to_f % 1 == 0 ? v.to_i.to_s : format("%.2f", v.to_f)

  def nearby(limit = 4)
    self.class.all.reject { |t| t.slug == slug }.sort_by { |t| distance_to(t) }.first(limit)
  end

  def distance_to(other)
    rad = Math::PI / 180
    a = Math.sin((other.latitude - latitude) * rad / 2)**2 + Math.cos(latitude * rad) * Math.cos(other.latitude * rad) * Math.sin((other.longitude - longitude) * rad / 2)**2
    (3958.8 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))).round
  end
end
