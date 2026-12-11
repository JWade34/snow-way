require "test_helper"

class PassSnowTallyTest < ActiveSupport::TestCase
  TODAY = Date.new(2027, 1, 4)

  def make(pass, n)
    Array.new(n) { |i| Resort.create!(name: "#{pass} #{i}", slug: "#{pass}-#{i}", pass:, country: "USA", latitude: 40, longitude: -106, nearest_airport_code: "DEN", state_province: "Colorado") }
  end

  def noaa(resort, inches_by_day)
    inches_by_day.each { |day, v| SnowObservation.create!(resort:, observed_on: day, source: "noaa", station_id: "x", new_snow_in: v) }
  end

  test "averages this month's measured new snow per resort and ranks the passes" do
    epic, ikon = make("epic", 5), make("ikon", 5)
    epic.each { |r| noaa(r, { Date.new(2026, 12, 31) => 20, TODAY - 3 => 2, TODAY - 2 => 2, TODAY => 0 }) } # December doesn't count
    ikon.each_with_index { |r, i| noaa(r, { TODAY - 3 => 5 + i, TODAY - 1 => 1, TODAY => 0 }) }
    t = PassSnowTally.new(TODAY).sides
    assert_equal %w[ikon epic], t[:sides].map(&:pass)
    assert_equal [ 8.0, 4.0 ], t[:sides].map(&:average) # ikon: 6..10 + 1, avg 8
    assert_equal "ikon 4", t[:sides].first.leaders.first.first.name
    assert_equal Date.new(2027, 1, 1), t[:from]
  end

  test "SNOTEL new snow is the rise in depth, counting the 1st from the 31st" do
    epic, ikon = make("epic", 5), make("ikon", 5)
    (epic + ikon).each do |r|
      { Date.new(2026, 12, 31) => 40, Date.new(2027, 1, 1) => 46, Date.new(2027, 1, 2) => 44, Date.new(2027, 1, 3) => 50 }.each do |day, depth|
        SnowObservation.create!(resort: r, observed_on: day, source: "snotel", station_id: "s", snow_depth_in: depth)
      end
    end
    assert_equal [ 12.0, 12.0 ], PassSnowTally.new(TODAY).sides[:sides].map(&:average) # +6 on the 1st, settling 0, +6
  end

  test "no score until both passes have 5 resorts reporting" do
    make("epic", 5).each { |r| noaa(r, { TODAY => 3, TODAY - 1 => 1 }) }
    make("ikon", 4).each { |r| noaa(r, { TODAY => 3, TODAY - 1 => 1 }) }
    assert_nil PassSnowTally.new(TODAY).sides
  end
end
