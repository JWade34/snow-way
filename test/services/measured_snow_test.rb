require "test_helper"

class MeasuredSnowTest < ActiveSupport::TestCase
  NOW = Time.utc(2026, 12, 12, 16, 0) # 8 AM in the station's PST hours

  # Hourly readings in the station's own clock (UTC-8), oldest first.
  def station(depths, precip)
    start = Time.utc(2026, 12, 10, 8, 0)
    values = ->(list) { list.each_with_index.map { |v, i| { "date" => (start + i.hours).strftime("%Y-%m-%d %H:%M"), "value" => v } } }
    { "stationTriplet" => "1040:CO:SNTL", "data" => [
      { "stationElement" => { "elementCode" => "SNWD" }, "values" => values.(depths) },
      { "stationElement" => { "elementCode" => "PREC" }, "values" => values.(precip) } ] }
  end

  test "new snow is depth now minus the low point in each window" do
    depths = [ 11 ] * 36 + [ 12, 14, 17, 19, 20, 20 ] + [ 20 ] * 7 # 49 hours, last reading 8 AM PST on 12/12
    precip = [ 4.9 ] * 36 + [ 5.0, 5.2, 5.4, 5.5, 5.6, 5.6 ] + [ 5.6 ] * 7
    g = MeasuredSnow.gains(station(depths, precip), -8.0, NOW)
    assert_equal 9.0, g[:measured_24h_in]
    assert_equal 9.0, g[:measured_48h_in]
    assert_equal 8.0, g[:measured_12h_in] # the 12-hour window starts after the first inch
    assert_equal Time.utc(2026, 12, 12, 16, 0), g[:measured_at]
  end

  test "a depth jump without precipitation is a sensor bump, not snow" do
    depths = [ 11 ] * 45 + [ 15 ] * 4
    g = MeasuredSnow.gains(station(depths, [ 4.9 ] * 49), -8.0, NOW)
    assert_equal 0.0, g[:measured_24h_in]
  end

  test "one jittery reading doesn't count as snow" do
    depths = [ 11 ] * 47 + [ 16, 11 ]
    precip = [ 4.9 ] * 40 + [ 5.0 ] * 9
    assert_equal 0.0, MeasuredSnow.gains(station(depths, precip), -8.0, NOW)[:measured_24h_in]
  end

  test "a silent station gives nothing" do
    assert_nil MeasuredSnow.gains(station([ 11 ] * 49, [ 4.9 ] * 49), -8.0, NOW + 10.hours)
    assert_nil MeasuredSnow.gains(station([ 11 ] * 49, [ 4.9 ] * 49), nil, NOW)
  end

  test "the resort page and the overnight alert use a fresh measurement" do
    vail = resorts(:vail)
    vail.update_columns(measured_12h_in: 6, measured_24h_in: 7, measured_48h_in: 8, measured_at: 1.hour.ago)
    summary = ResortSummary.new(vail)
    assert summary.measured?
    assert_equal 7.0, summary.last_24h
    assert_equal 8.0, summary.recent
    assert_equal 6.0, vail.overnight_snow
    assert_equal 8.0, Resort.recent_totals[vail.id]

    vail.update_columns(measured_at: 6.hours.ago)
    refute ResortSummary.new(vail).measured?
  end
end
