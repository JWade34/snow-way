# Ikon vs Epic, this month so far: measured new snow at each pass's North American resorts that have a snow station
# (SnowObservation). Feeds the running score on /ikon-vs-epic and the "Ikon vs Epic January Snow" App Store event.
# New snow per resort: NOAA observers' daily snowfall, or for SNOTEL stations the day-over-day gains in snow depth
# (settling makes that an undercount, the same for both passes). The score is the average per resort, so the pass
# with more resorts doesn't win on count alone.
class PassSnowTally
  MIN_RESORTS = 5 # per pass, before the score is shown
  Side = Struct.new(:pass, :average, :resorts, :leaders, keyword_init: true)

  def self.current(today = Date.current)
    Rails.cache.fetch([ "pass-snow-tally", today ], expires_in: 1.hour) { new(today).sides }
  end

  def initialize(today)
    @from, @to = today.beginning_of_month, today
  end

  attr_reader :from, :to

  # nil until both passes have enough resorts reporting this month.
  def sides
    na = Resort.north_america.to_a
    totals = new_snow(na.map(&:id))
    sides = { "epic" => na.select(&:on_epic?), "ikon" => na.select(&:on_ikon?) }.map do |pass, list|
      measured = list.select { |r| totals.key?(r.id) }
      next if measured.size < MIN_RESORTS
      Side.new(pass:, resorts: measured.size, average: (measured.sum { |r| totals[r.id] } / measured.size).round(1),
               leaders: measured.sort_by { |r| -totals[r.id] }.first(3).map { |r| [ r, totals[r.id].round ] })
    end
    sides.compact.size == 2 ? { from:, to:, sides: sides.sort_by { |s| -s.average } } : nil
  end

  private

  # resort_id => inches of new snow from the 1st through today. The day before the 1st is read too, as the starting
  # depth for SNOTEL gains on the 1st.
  def new_snow(ids)
    rows = SnowObservation.where(resort_id: ids, observed_on: (from - 1)..to).order(:observed_on)
      .pluck(:resort_id, :observed_on, :source, :snow_depth_in, :new_snow_in)
    rows.group_by(&:first).each_with_object({}) do |(id, list), out|
      inches =
        if list.first[2] == "noaa"
          list.select { |r| r[1] >= from }.sum { |r| r[4].to_f }
        else
          list.each_cons(2).sum { |(_, d1, _, a, _), (_, d2, _, b, _)| a && b && d2 == d1 + 1 && d2 >= from ? [ b - a, 0 ].max.to_f : 0.0 }
        end
      out[id] = inches if list.count { |r| r[1] >= from } >= ((to - from).to_i + 1) / 2.0 # reported at least half the days
    end
  end
end
