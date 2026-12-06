# "When does it snow in New England?" (/when-does-it-snow-in-new-england). New England has no USDA SNOTEL stations, so
# unlike the western SnowTiming studies this uses measured daily snowfall (inches) from NOAA GHCN-Daily weather stations
# near 20 ski areas, 10 winters. db/new_england_snowfall.yml holds the per-station numbers and the method.
class NewEnglandSnowfall
  FILE = Rails.root.join("db/new_england_snowfall.yml")
  MONTHS = [ 11, 12, 1, 2, 3, 4, 5 ].freeze
  DAYS = { 11 => 30, 12 => 31, 1 => 31, 2 => 28, 3 => 31, 4 => 30, 5 => 31 }.freeze
  SLUG = "new-england".freeze
  PATH = "/when-does-it-snow-in-new-england".freeze

  def self.data
    @data = nil if Rails.env.development?
    @data ||= YAML.load_file(FILE)
  end

  def name = "New England"
  def path = PATH
  def month_name(m) = Date::MONTHNAMES[m]
  def updated_on = Date.parse(self.class.data["generated_on"])
  def region = self.class.data["regional_average"]
  def month(m) = region["months"][m]
  def snowiest_month = region["snowiest_month"]
  def season_total = region["season_total_in"]
  def station_count = region["stations_counted"]
  def stations = self.class.data["stations"].select { |_, s| s["counts_in_regional_average"] }
  def snowiest_counts = region["station_snowiest_month_counts"]

  # Days in the month with an inch or more, at the regional rate.
  def snow_days(m) = (month(m)["snow_day_pct"] * DAYS[m] / 100.0).round

  def resorts
    @resorts ||= Resort.where(slug: self.class.data["resorts_covered"]).sort_by(&:name)
  end

  def uncovered
    @uncovered ||= Resort.where(slug: self.class.data["resorts_not_covered"]).sort_by(&:name)
  end

  # [resort, station, snowiest month, season inches, pairing] per covered resort, snowiest season first.
  def resort_rows
    @resort_rows ||= resorts.filter_map do |r|
      id, st = stations.find { |_, s| Array(s["resorts"]).include?(r.slug) }
      next unless st
      months = st["months"]
      top = MONTHS.max_by { |m| months[m]["snowfall_in"] }
      [ r, st, top, MONTHS.sum { |m| months[m]["snowfall_in"] }.round(1), st["pairing"][r.slug] ]
    end.sort_by { |row| -row[3] }
  end

  def elevations = stations.values.map { |s| s["elevation_ft"] }

  def answer
    jan, feb, mar = month(1), month(2), month(3)
    "January and February, almost equally. Weather stations near 20 New England ski areas measured #{jan["share_of_season_pct"].round}% of the season's snow in January and " \
      "#{feb["share_of_season_pct"].round}% in February over 10 winters. March still brings #{mar["share_of_season_pct"].round}%, in fewer but bigger storms: " \
      "new snow on #{mar["snow_day_pct"].round}% of March days, against #{feb["snow_day_pct"].round}% in February."
  end

  def faqs
    nov, dec, apr = month(11), month(12), month(4)
    core = [ 12, 1, 2, 3 ].sum { |m| month(m)["share_of_season_pct"] }.round
    [
      { question: "What is the snowiest month in New England?", answer: answer },
      { question: "When does New England ski season get reliable snow?", answer: "December through March brings about #{core}% of the season's snow at stations near New England ski areas. November brings #{nov["share_of_season_pct"].round}% and December #{dec["share_of_season_pct"].round}%, so early-season trips lean on snowmaking." },
      { question: "Is there still snow in New England in April?", answer: "April brings about #{apr["share_of_season_pct"].round}% of the season's new snow at these stations, with an inch or more on #{apr["snow_day_pct"].round}% of days. Spring skiing runs on the base built in January through March." },
      { question: "How much snow falls near New England ski areas in a season?", answer: "About #{season_total.round} inches a season on average at the #{station_count} weather stations used here, from November to May. The stations sit in valleys and at base areas, below the lifts, so the slopes get more." },
      { question: "Where does this data come from?", answer: "NOAA's Global Historical Climatology Network daily snowfall records, 2015-16 to 2024-25, from #{station_count} weather stations within about 20 km of 20 ski areas in Vermont, New Hampshire, Maine and Massachusetts." }
    ]
  end
end
