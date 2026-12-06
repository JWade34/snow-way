# Nonstop flights from warm-weather cities to ski airports (db/ski_flights.yml, winter 2026-27, every route sourced).
# From Houston, Dallas, Atlanta or Florida the nearest ski resort is 10+ hours by car, so most skiers fly: these rows
# answer "can I fly nonstop to a ski resort from <city>?" on the closest-ski-resort pages.
module SkiFlights
  FILE = Rails.root.join("db/ski_flights.yml")
  # Ski-town airports first (land closest to the slopes), then the big hubs.
  ORDER = %w[EGE ASE HDN MTJ GUC DRO JAC BZN SAF RNO BOI DEN SLC].freeze
  # The ski areas each airport serves, for the table.
  SERVES = { "DEN" => "Winter Park, Summit County, Vail by car", "SLC" => "Alta, Snowbird, Park City, Deer Valley",
             "SAF" => "Ski Santa Fe, Taos", "BOI" => "Bogus Basin, Tamarack" }.freeze
  # The ski town each airport is for, in plain words for answers.
  TOWNS = { "EGE" => "Vail", "ASE" => "Aspen", "HDN" => "Steamboat", "MTJ" => "Telluride", "GUC" => "Crested Butte",
            "DRO" => "Purgatory", "JAC" => "Jackson Hole", "BZN" => "Big Sky", "SAF" => "Taos and Santa Fe",
            "RNO" => "Lake Tahoe", "BOI" => "Bogus Basin" }.freeze
  Dest = Data.define(:code, :name, :routes)

  module_function

  def data
    @data = nil if Rails.env.development?
    @data ||= YAML.load_file(FILE)
  end

  def checked_on = Date.parse(data["checked_on"].to_s)
  def airport(code) = data.dig("airports", code) || code
  def codes(city_slugs) = Array(city_slugs).flat_map { |c| Array(data.dig("origins", c)) }.uniq

  # Destinations reachable nonstop from these city pages, ski-town airports first.
  def for(city_slugs)
    from = codes(city_slugs)
    routes = data["routes"].select { |r| from.include?(r["from"]) }
    routes.group_by { |r| r["to"] }.sort_by { |to, _| ORDER.index(to) || 99 }
      .map { |to, rs| Dest.new(code: to, name: airport(to), routes: rs.sort_by { |r| from.index(r["from"]) }) }
  end

  # "Dec 17 to Mar 27", "Year-round", "Flying now" or "Seasonal" from the sourced season text.
  def season(r)
    s = r["season"].to_s
    return "Seasonal" if s.blank?
    return "Flying now" if s.start_with?("operating now")
    return "Year-round#{", until Apr 4 (airport closes for runway work)" if r["to"] == "ASE"}" if s.start_with?("year-round")
    s.gsub(/, 20\d\d/, "")
  end

  def airlines(r) = Array(r["airlines"]).presence&.join(", ") || "Airline not listed"
end
