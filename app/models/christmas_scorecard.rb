# The Christmas ski resort scorecard on /best-ski-resorts-for-christmas and the "Christmas at a glance" table on each
# Christmas town page. Everything is measured, never estimated:
# - December days with new snow: 10 seasons of station data (PowderOdds, SNOTEL where measured, NOAA otherwise).
# - Christmas Day snow on the ground: WhiteChristmas (USDA SNOTEL, every Christmas since the station's record starts).
# - Pass rules over Christmas week: the blackout dates page (epicpass.com and ikonpass.com, checked 2026-11-24).
module ChristmasScorecard
  # Epic Local Pass peak-date restrictions (Dec 26 to 31) apply only here (epicpass.com peak restricted dates).
  EPIC_LOCAL_RESTRICTED = %w[vail beaver-creek whistler-blackcomb park-city heavenly northstar kirkwood stowe].freeze
  # Arapahoe Basin says Ikon Base holders have no blackout dates (arapahoebasin.com pass benefits 26-27).
  IKON_BASE_OPEN = %w[arapahoe-basin].freeze

  Row = Data.define(:resort, :dec_days, :deep, :median, :fresh, :years) do
    def white? = !deep.nil?
  end

  module_function

  def dec = SkiMonth.find("december")

  def odds(resort) = PowderOdds.measured(resort)&.dig(12) || PowderOdds.weather(resort)&.dig(12)

  def white_index
    @white_index = nil if Rails.env.development?
    @white_index ||= WhiteChristmas.rows.index_by { |w| w.resort.id }
  end

  def row(resort)
    o = odds(resort)
    w = white_index[resort.id]
    Row.new(resort: resort, dec_days: o && dec.powder_days(o), deep: w&.deep, median: w&.median, fresh: w&.fresh, years: w&.years)
  end

  # The resorts most likely to be deep and white on Christmas Day: 2 feet or more on the ground most often, then the
  # deepest typical Christmas Day snow, then the most December snow days.
  def top(limit = 20)
    WhiteChristmas.rows.map { |w| row(w.resort) }
      .sort_by { |r| [ -r.deep, -r.median, -(r.dec_days || 0), r.resort.name ] }.first(limit)
  end

  # Plain words on what each pass does over Christmas week at this resort.
  def pass_label(resort)
    case resort.pass
    when "epic"
      EPIC_LOCAL_RESTRICTED.include?(resort.slug) ? "Epic. Local Pass blocked Dec 26 to 31" : "Epic. Local Pass works all week"
    when "ikon"
      IKON_BASE_OPEN.include?(resort.slug) ? "Ikon. Base Pass works all week" : "Ikon. Base Pass may be blocked Dec 26 to 30"
    else
      "Independent. Buy tickets ahead"
    end
  end

  def pass_short(resort)
    case resort.pass
    when "epic" then EPIC_LOCAL_RESTRICTED.include?(resort.slug) ? "Epic (Local blocked)" : "Epic (Local OK)"
    when "ikon" then IKON_BASE_OPEN.include?(resort.slug) ? "Ikon (Base OK)" : "Ikon"
    else "Independent"
    end
  end

  # Picks for "best ski resort for Christmas if you want...", all derived from the data above.
  def picks
    t = top(60)
    by_state = ->(states) { t.find { |r| states.include?(r.resort.state_province) } }
    {
      deepest: t.first,
      colorado: by_state.([ "Colorado" ]),
      utah: by_state.([ "Utah" ]),
      california: by_state.([ "California", "Nevada" ]),
      northwest: by_state.([ "Washington", "Oregon" ]),
      rockies: by_state.([ "Wyoming", "Montana", "Idaho" ])
    }.compact
  end
end
