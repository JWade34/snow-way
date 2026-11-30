# Sourced lift ticket prices (db/lift_tickets.yml). Pages exist only where a 2026-27 price has a cited source.
module LiftTickets
  FILE = Rails.root.join("db/lift_tickets.yml")
  SEASON = "2026-27".freeze

  module_function

  def data
    @data = nil if Rails.env.development?
    @data ||= YAML.load_file(FILE, permitted_classes: [ Date ])
  end

  def checked_on
    data["checked_on"]
  end

  def publishable
    (data["resorts"] || {}).select { |_, d| d["season"] == SEASON && (d["window_high"] || d["window_low"]) && Array(d["sources"]).any? }
  end

  def slugs
    publishable.keys
  end

  def for(resort)
    publishable[resort.slug]
  end

  # Standard regular-season adult full-day price (window, or the standard online price where there is no window).
  # Dynamic "from" prices are left out so resorts compare on the same basis.
  def regular(resort)
    d = (data["resorts"] || {})[resort.slug]
    d && d["season"].to_s == SEASON && Array(d["sources"]).any? && d["adult_day_regular"].presence&.to_f
  end

  # [[resort, price], ...] cheapest first, among resorts with a comparable regular price.
  def cheapest(resorts)
    resorts.filter_map { |r| (p = regular(r)) && [ r, p ] }.sort_by(&:last)
  end
end
