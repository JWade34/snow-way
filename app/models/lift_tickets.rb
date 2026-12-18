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

  # Highest reported adult window price this season (the number every publishable resort has, or its only price).
  def top_price(d)
    (d["window_high"] || d["window_low"])&.to_f
  end

  # Facts that only this resort's page can say: where its price ranks among the resorts we track, how it compares
  # with the rest of its state, price per 1,000 ft of vertical, and the day a season pass pays for itself.
  # Everything comes from sourced prices in db/lift_tickets.yml and db/pass_price_history.yml.
  Comparison = Data.define(:price, :rank, :count, :median, :region_peers, :per_1000_ft, :pass_breakeven)

  def comparison(resort)
    d = self.for(resort) or return
    price = top_price(d)
    prices = publishable.transform_values { |v| top_price(v) }.compact
    sorted = prices.values.sort.reverse
    median = sorted[sorted.size / 2]
    peers = Resort.where(slug: prices.keys - [ resort.slug ]).select { |r| r.region_name == resort.region_name }
                  .map { |r| [ r, prices[r.slug] ] }.sort_by { |_, p| -p }
    per_ft = (price / resort.vertical_drop * 1000).round if resort.vertical_drop.to_i >= 300
    Comparison.new(price: price, rank: sorted.index(price) + 1, count: sorted.size, median: median,
                   region_peers: peers, per_1000_ft: per_ft, pass_breakeven: pass_breakeven(resort, price))
  end

  # [{ name:, price:, days:, as_of: }] for each pass the resort is on, using the latest sourced adult price.
  def pass_breakeven(resort, day_price)
    keys = { "epic" => %w[epic], "ikon" => %w[ikon], "both" => %w[epic ikon] }[resort.pass] || []
    keys.filter_map do |k|
      pass = PassPriceHistory.find(k)
      step = pass&.latest
      next unless step && day_price.positive?
      { name: pass.name, price: step.adult, days: (step.adult / day_price).ceil, as_of: step.date, off_sale: pass.off_sale? }
    end
  end
end
