require "test_helper"
require "minitest/mock"

class ForecastVerificationTest < ActiveSupport::TestCase
  test "capture freezes today's forecast with lead days, skips past days, and never overwrites the first copy" do
    today = Date.current
    count = ForecastSnapshot.capture!(today)
    assert_operator count, :>, 0
    sat = ForecastSnapshot.find_by!(resort: resorts(:vail), issued_on: today, valid_on: today + 2)
    assert_equal 2, sat.lead_days
    assert_equal 6.0, sat.snowfall_inches
    assert_nil ForecastSnapshot.find_by(issued_on: today, valid_on: today - 1)

    snow_forecasts(:vail_saturday).update!(snowfall_inches: 20)
    ForecastSnapshot.capture!(today)
    assert_equal 6.0, sat.reload.snowfall_inches
  end

  test "SNOTEL depth and water land in one row per day" do
    body = [ { "stationTriplet" => "1:CO:SNTL", "data" => [
      { "stationElement" => { "elementCode" => "SNWD" }, "values" => [ { "date" => "2026-12-08", "value" => 30 }, { "date" => "2026-12-09", "value" => -99 } ] },
      { "stationElement" => { "elementCode" => "WTEQ" }, "values" => [ { "date" => "2026-12-08", "value" => 8.1, "median" => 9.4 } ] } ] } ]
    PowderOdds.stub(:station, ->(r) { r == resorts(:vail) ? { "triplet" => "1:CO:SNTL" } : nil }) do
      SnowDepth.stub(:fetch_json, body) do
        rows = SnowObservation.snotel_rows(Date.new(2026, 12, 9))
        assert_equal 1, rows.size
        assert_equal({ snow_depth_in: 30, swe_in: 8.1, median_swe_in: 9.4 }, rows.first.slice(:snow_depth_in, :swe_in, :median_swe_in))
        assert_equal "snotel", rows.first[:source]
      end
    end
  end

  test "NOAA trace counts as zero, missing is skipped, and re-recording updates instead of duplicating" do
    body = { "data" => [ [ "2026-12-07", "T", "4" ], [ "2026-12-08", "M", "M" ], [ "2026-12-09", "3.5", "7" ] ] }
    PowderOdds.stub(:station, nil) do
      PowderOdds.stub(:weather_station, ->(r) { r == resorts(:vail) ? { "sid" => "123" } : nil }) do
        SnowDepth.stub(:fetch_json, body) do
          assert_equal 2, SnowObservation.record!(Date.new(2026, 12, 9))
          SnowObservation.record!(Date.new(2026, 12, 9))
        end
      end
    end
    assert_equal 2, SnowObservation.where(resort: resorts(:vail)).count
    assert_equal 0.0, SnowObservation.find_by!(observed_on: Date.new(2026, 12, 7)).new_snow_in
    assert_equal 3.5, SnowObservation.find_by!(observed_on: Date.new(2026, 12, 9)).new_snow_in
  end
end
