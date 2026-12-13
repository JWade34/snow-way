# The white Christmas odds data study: how often each western ski resort had snow on the ground on Christmas Day, and how
# often new snow fell on Christmas Eve or Christmas Day, from USDA SNOTEL measurements (db/christmas_snow.yml, written by
# bin/rails resorts:christmas_snow). Measured data only: resorts without an approved station are left out, never estimated.
# Resorts that share a station (Alta and Snowbird, for example) are listed separately but count once in averages.
module WhiteChristmas
  FILE = Rails.root.join("db/christmas_snow.yml")
  DEEP = 24 # inches on the ground: a solid base for most terrain
  BASE = 12 # inches: enough to ski groomed runs
  PATH = "/white-christmas-odds".freeze

  Row = Data.define(:resort, :years, :white, :base, :deep, :fresh, :median, :low, :high) do
    def region = WhiteChristmas.region_for(resort)
  end

  module_function

  def data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? YAML.load_file(FILE) : { "resorts" => {} }
  end

  def updated_on = (Date.parse(data["generated_on"].to_s) rescue Date.current)
  def first_year = christmases.flat_map(&:keys).min
  def last_year = christmases.flat_map(&:keys).max
  def christmases = data["resorts"].values.map { |v| v["christmases"] }

  def pct(list) = (list.count(true) * 100.0 / list.size).round

  # One row per resort with data, deepest typical Christmas snow first.
  def rows
    @rows = nil if Rails.env.development?
    @rows ||= begin
      resorts = Resort.where(slug: data["resorts"].keys).index_by(&:slug)
      data["resorts"].filter_map do |slug, v|
        r = resorts[slug] or next
        next unless PowderOdds.measured(r)
        c = v["christmases"].values
        depths = c.map { |x| x["depth_in"].to_i }.sort
        Row.new(resort: r, years: c.size, white: pct(depths.map { |d| d >= 1 }), base: pct(depths.map { |d| d >= BASE }),
                deep: pct(depths.map { |d| d >= DEEP }), fresh: pct(c.map { |x| x["new_snow"] }),
                median: median(depths), low: depths.first, high: depths.last)
      end.sort_by { |r| [ -r.deep, -r.median, r.resort.name ] }
    end
  end

  def median(sorted) = sorted.size.odd? ? sorted[sorted.size / 2] : ((sorted[sorted.size / 2 - 1] + sorted[sorted.size / 2]) / 2.0).round

  # One row per SNOTEL station, for averages.
  def stations(list = rows) = list.uniq { |r| PowderOdds.station(r.resort)&.dig("triplet") || r.resort.slug }

  def avg(list, attr) = list.empty? ? 0 : (list.sum(&attr) / list.size.to_f).round

  def region_for(resort) = PowderStudy::REGIONS.find { |_, states| states.include?(resort.state_province) }&.first || resort.state_province

  # [[region, rows, station count, avg deep %, avg fresh %, median of medians], ...] best odds first.
  def regions
    rows.group_by(&:region).map do |name, list|
      st = stations(list)
      [ name, list, st.size, avg(st, :deep), avg(st, :fresh), median(st.map(&:median).sort) ]
    end.sort_by { |_, _, _, deep, _, med| [ -deep, -med ] }
  end

  def every_year_deep = rows.select { |r| r.deep == 100 }
  def every_year_white = stations.count { |r| r.white == 100 }

  def subset(rule) = rows.select { |r| rule.call(r.resort) }
  def state(name) = subset(->(r) { r.state_province == name })
  def tahoe = subset(Region::GROUPS["Lake Tahoe"])

  def answer
    st = stations
    sure = every_year_deep.map { |r| r.resort.name }
    "SnowWay's count of #{rows.size} western ski resorts with USDA snow stations shows Christmas is almost always white: #{every_year_white} of #{st.size} " \
      "stations had snow on the ground every Christmas from #{first_year} to #{last_year}. A deep Christmas is less certain: the average resort had " \
      "#{DEEP}+ inches on December 25 in #{avg(st, :deep)}% of years, and new snow fell on Christmas Eve or Christmas Day in #{avg(st, :fresh)}% of years. " \
      "The surest bets#{sure.size > 1 ? " were" : " was"} #{sure.first(5).to_sentence}#{sure.size > 5 ? " and #{sure.size - 5} more" : ""}, with #{DEEP}+ inches every Christmas."
  end

  def area_answer(label, list)
    st = stations(list)
    return nil if st.empty?
    best = list.max_by { |r| [ r.deep, r.median ] }
    "Usually, in the mountains. At #{list.size} #{label} ski resorts with USDA snow stations, there was snow on the ground every Christmas " \
      "at #{st.count { |r| r.white == 100 }} of #{st.size} stations, #{DEEP}+ inches in #{avg(st, :deep)}% of years on average, and new snow on " \
      "Christmas Eve or Day in #{avg(st, :fresh)}% of years (#{first_year}-#{last_year}). The best odds: #{best.resort.name}, with #{DEEP}+ inches in " \
      "#{best.deep}% of Christmases and a typical depth of #{best.median} inches."
  end

  def faqs
    st = stations
    top = rows.first(5)
    fresh_top = rows.max_by { |r| [ r.fresh, r.median ] }
    low = rows.min_by { |r| [ r.deep, r.median ] }
    [
      { question: "What are the odds of a white Christmas at a ski resort?", answer: answer },
      { question: "Which ski resorts are most likely to have snow at Christmas?",
        answer: "By measured snow on Christmas Day #{first_year}-#{last_year}: #{top.map { |r| "#{r.resort.name} (#{DEEP}+ inches in #{r.deep}% of years, typically #{r.median} inches)" }.to_sentence}. " \
                "By region, #{regions.first(2).map(&:first).to_sentence} had the best odds." },
      { question: "Will it snow on Christmas in Colorado?", answer: area_answer("Colorado", state("Colorado")) },
      { question: "Will it snow on Christmas in Utah?", answer: area_answer("Utah", state("Utah")) },
      { question: "Will there be snow at Lake Tahoe for Christmas?", answer: area_answer("Lake Tahoe", tahoe) },
      { question: "How often does it snow on Christmas Day at ski resorts?",
        answer: "New snow (about an inch or more) fell on Christmas Eve or Christmas Day in #{avg(st, :fresh)}% of years at the average western ski resort station. " \
                "#{fresh_top.resort.name} had the best odds of fresh Christmas snow, #{fresh_top.fresh}% of years. The thinnest Christmases were at " \
                "#{low.resort.name} (#{low.region}), with #{DEEP}+ inches in #{low.deep}% of years and a typical depth of #{low.median} inches." }
    ].select { |f| f[:answer] }
  end
end
