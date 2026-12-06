# The holiday weekend snow studies: how deep the snow was and how often new snow fell over MLK weekend and Presidents' Day
# weekend at each western ski resort, from USDA SNOTEL measurements (db/holiday_snow.yml, written by
# bin/rails resorts:holiday_snow). Measured data only: resorts without an approved station are left out, never estimated.
# Resorts that share a station (Alta and Snowbird, for example) are listed separately but count once in averages.
module HolidaySnow
  FILE = Rails.root.join("db/holiday_snow.yml")
  DEEP = 36 # inches on the ground on Saturday: most terrain open, rocks covered
  BASE = 24 # inches: a solid base for groomed runs

  Holiday = Data.define(:key, :name, :short, :path, :month, :blurb, :passes) do
    def monday(year) = HolidaySnow.monday(key, year)
    def next_monday(today = Date.current)
      m = monday(today.year)
      m >= today - 1 ? m : monday(today.year + 1)
    end
    def next_weekend(today = Date.current) = (next_monday(today) - 2)..next_monday(today)
  end

  HOLIDAYS = {
    "mlk" => { name: "MLK weekend", short: "MLK", path: "/mlk-weekend-skiing", month: 1,
               blurb: "Martin Luther King Jr. Day is the third Monday of January",
               passes: "Ikon Base Pass: blocked January 16 to 17, 2027 at select resorts (not Arapahoe Basin). Epic Local and Epic Day Pass: " \
                       "blocked January 16 at Vail, Beaver Creek, Whistler Blackcomb, Park City, Heavenly, Northstar, Kirkwood and Stowe; Breckenridge, Keystone " \
                       "and Crested Butte stay open on Epic Local. Indy Base Pass: each resort can block January 16 to 18. The full Epic, " \
                       "full Ikon and Mountain Collective passes have no blackout dates." },
    "presidents" => { name: "Presidents' Day weekend", short: "Presidents' Day", path: "/presidents-day-weekend-skiing", month: 2,
                      blurb: "Presidents' Day is the third Monday of February",
                      passes: "Ikon Base Pass: blocked February 13 to 14, 2027 at select resorts (not Arapahoe Basin). Epic Local and Epic Day " \
                              "Pass: blocked February 13 to 14 at Vail, Beaver Creek, Whistler Blackcomb, Park City, Heavenly, Northstar, Kirkwood and Stowe; " \
                              "Breckenridge, Keystone and Crested Butte stay open on Epic Local. Indy Base Pass: each resort can block February " \
                              "13 to 15. The full Epic, full Ikon and Mountain Collective passes have no blackout dates." }
  }.freeze

  Row = Data.define(:resort, :years, :deep, :base, :fresh, :median, :low, :high, :avg_days) do
    def region = WhiteChristmas.region_for(resort)
  end

  module_function

  # Third Monday of the holiday's month.
  def monday(key, year)
    first = Date.new(year, HOLIDAYS.fetch(key)[:month], 1)
    first + ((1 - first.wday) % 7) + 14
  end

  def holiday(key) = Holiday.new(key: key, **HOLIDAYS.fetch(key))
  def all = HOLIDAYS.keys.map { |k| holiday(k) }

  def data
    @data = nil if Rails.env.development?
    @data ||= File.exist?(FILE) ? YAML.load_file(FILE) : { "resorts" => {} }
  end

  def updated_on = (Date.parse(data["generated_on"].to_s) rescue Date.current)

  def years(key) = data["resorts"].values.flat_map { |v| v.fetch(key, {}).keys }.uniq.sort
  def first_year(key) = years(key).first
  def last_year(key) = years(key).last

  def pct(list) = list.empty? ? 0 : (list.count(true) * 100.0 / list.size).round

  # One row per resort with data, best odds of a deep, fresh weekend first.
  def rows(key)
    @rows = nil if Rails.env.development?
    (@rows ||= {})[key] ||= begin
      resorts = Resort.where(slug: data["resorts"].keys).index_by(&:slug)
      data["resorts"].filter_map do |slug, v|
        r = resorts[slug] or next
        next unless PowderOdds.measured(r)
        w = v.fetch(key, {}).values
        next if w.size < 10
        depths = w.map { |x| x["depth_in"].to_i }.sort
        days = w.map { |x| x["new_snow_days"].to_i }
        Row.new(resort: r, years: w.size, deep: pct(depths.map { |d| d >= DEEP }), base: pct(depths.map { |d| d >= BASE }),
                fresh: pct(days.map(&:positive?)), median: WhiteChristmas.median(depths), low: depths.first, high: depths.last,
                avg_days: (days.sum / days.size.to_f).round(1))
      end.sort_by { |r| [ -(r.deep + r.fresh), -r.median, r.resort.name ] }
    end
  end

  def stations(list) = list.uniq { |r| PowderOdds.station(r.resort)&.dig("triplet") || r.resort.slug }
  def avg(list, attr) = list.empty? ? 0 : (list.sum(&attr) / list.size.to_f).round

  # [[region, rows, station count, avg deep %, avg fresh %, median of medians], ...] best odds first.
  def regions(key)
    rows(key).group_by(&:region).map do |name, list|
      st = stations(list)
      [ name, list, st.size, avg(st, :deep), avg(st, :fresh), WhiteChristmas.median(st.map(&:median).sort) ]
    end.sort_by { |_, _, _, deep, fresh, med| [ -(deep + fresh), -med ] }
  end

  def best(key, n = 5) = rows(key).first(n)
  def range(key) = "#{first_year(key)}-#{last_year(key)}"

  def answer(key)
    h = holiday(key)
    list = rows(key)
    st = stations(list)
    top = best(key, 3)
    "Over #{h.name} #{range(key)}, the average western ski resort snow station had #{DEEP}+ inches on the ground in #{avg(st, :deep)}% of years " \
      "and new snow on at least one day of the 3-day weekend in #{avg(st, :fresh)}% of years. The best odds of a deep, fresh weekend were at " \
      "#{top.map { |r| "#{r.resort.name} (#{DEEP}+ inches in #{r.deep}% of years, new snow in #{r.fresh}%)" }.to_sentence}."
  end

  def area_answer(key, label, list)
    st = stations(list)
    return nil if st.empty?
    h = holiday(key)
    b = list.first
    "At #{list.size} #{label} ski resorts with USDA snow stations, #{h.name} #{range(key)} had #{DEEP}+ inches on the ground in #{avg(st, :deep)}% " \
      "of years on average and new snow over the weekend in #{avg(st, :fresh)}% of years. The best odds: #{b.resort.name}, with a typical depth of " \
      "#{b.median} inches and new snow in #{b.fresh}% of years."
  end

  def faqs(key)
    h = holiday(key)
    list = rows(key)
    st = stations(list)
    fresh_top = list.max_by { |r| [ r.fresh, r.median ] }
    nxt = h.next_weekend
    [
      { question: "Where is the best skiing on #{h.name}?", answer: answer(key) },
      { question: "When is #{h.name} #{nxt.last.year}?",
        answer: "#{h.blurb}. In #{nxt.last.year} that is Monday, #{nxt.last.strftime("%B %-d")}, so the 3-day weekend runs Saturday, " \
                "#{nxt.first.strftime("%B %-d")} to Monday, #{nxt.last.strftime("%B %-d")}." },
      { question: "Does it usually snow on #{h.name} at ski resorts?",
        answer: "About an inch or more of new snow fell on at least one day of the weekend in #{avg(st, :fresh)}% of years at the average western " \
                "ski resort station (#{range(key)}). #{fresh_top.resort.name} had the best odds, #{fresh_top.fresh}% of years." },
      { question: "Is there good snow in Colorado on #{h.name}?", answer: area_answer(key, "Colorado", list.select { |r| r.resort.state_province == "Colorado" }) },
      { question: "Is there good snow in Utah on #{h.name}?", answer: area_answer(key, "Utah", list.select { |r| r.resort.state_province == "Utah" }) },
      { question: "Is there good snow at Lake Tahoe on #{h.name}?", answer: area_answer(key, "Lake Tahoe", list.select { |r| Region::GROUPS["Lake Tahoe"].call(r.resort) }) }
    ].select { |f| f[:answer] }
  end
end
