require "test_helper"
require "minitest/mock"

class ResortSummaryTest < ActiveSupport::TestCase
  setup do
    @vail = ResortSummary.new(resorts(:vail).reload)
  end

  test "totals only the 7-day window" do
    assert_in_delta 6.5, @vail.total
    assert_in_delta 6.5, resorts(:vail).projected_snowfall_7_day
  end

  test "ranks against every resort with forecasts" do
    assert_equal 2, @vail.rank
    assert_equal 3, @vail.ranked_count
  end

  test "answer is dated and states total, rank, biggest day and recent snow" do
    answer = @vail.answer
    assert_includes answer, Date.current.strftime("%B %-d, %Y")
    assert_includes answer, "6.5\" of new snow forecast to fall at mid-mountain over the next 7 days"
    assert_includes answer, "ranks #2 of 3"
    assert_includes answer, "with 6.0\""
    assert_includes answer, "Already fallen: 2.0\" of new snow in the last 48 hours"
  end

  # 2027-01-02: Mountain High (no station) showed 24.8" "new snow in the last 24 hours" from the model, over a storm the
  # resort reported as about 1". Without a station, modelled past snow is not shown as snow that fell.
  test "a resort with no snow station gets no modelled new snow" do
    breck = resorts(:breckenridge)
    assert_not breck.snow_station?
    assert resorts(:vail).snow_station?
    (1..7).each { |d| breck.snow_forecasts.create!(forecast_date: Date.current - d, snowfall_inches: 24.8) }
    summary = ResortSummary.new(breck.reload)
    assert_not summary.past_snow?
    assert_equal 0.0, summary.last_24h
    assert_equal 0.0, summary.recent
    assert_nil summary.last_7_days
    assert_not_includes summary.answer, "Already fallen"
    assert_not_includes summary.snow_report_today, "new snow in the last 24 hours"
    assert_not_includes summary.snow_report_answer, "24.8"
    assert_not Resort.recent_totals.key?(breck.id)
    assert_equal 0.0, breck.recent_snowfall_48h
    assert_in_delta 2.0, Resort.recent_totals[resorts(:vail).id]
  end

  test "answer says whether the resort is open, delayed or scheduled" do
    resort = resorts(:vail)
    resort.update!(opening_date: Date.current - 5, opening_status: "opened")
    assert_includes ResortSummary.new(resort).answer, "is open for the"
    resort.update!(opening_date: Date.current + 4, opening_status: "delayed")
    assert_includes ResortSummary.new(resort).answer, "opening is delayed to"
    resort.update!(opening_date: Date.current - 4, opening_status: "delayed")
    assert_includes ResortSummary.new(resort).opening_answer, "hasn't announced a new date"
    resort.update!(opening_date: Date.current - 4, opening_status: nil)
    assert_not_includes ResortSummary.new(resort).answer, "open"
  end

  test "snow report today is one dated line with only the parts we have" do
    line = @vail.snow_report_today
    assert line.start_with?("Snow report for Vail, #{Date.current.strftime("%B %-d, %Y")}: ")
    assert_includes line, "6.5\" forecast over the next 7 days, most"
    assert_not_includes line, "open" # no opening date on file
    assert_not_includes line, "on the ground" # no measured depth
    resort = resorts(:vail)
    resort.update!(opening_date: Date.current - 5, opening_status: "opened")
    assert_includes ResortSummary.new(resort).snow_report_today, "open (opened #{(Date.current - 5).strftime("%b %-d")})"
    resort.update!(opening_date: Date.current + 3, opening_status: nil)
    assert_includes ResortSummary.new(resort).snow_report_today, "scheduled to open"
    assert_includes ResortSummary.new(resort).snow_report_answer, "Snow report for Vail"
    assert_includes ResortSummary.new(resorts(:alyeska)).snow_report_today, "no snow in the 7-day forecast"
  end

  test "snow on the ground shows only with a recent station reading" do
    resort = resorts(:vail)
    PowderOdds.stub(:any_station, { "name" => "Vail Mountain", "miles" => 1.2, "elev" => 10300 }) do
      resort.update!(snow_depth_in: 18, snow_depth_on: Date.current - 1)
      assert_includes ResortSummary.new(resort).snow_report_today, "18\" of snow on the ground at the Vail Mountain station"
      resort.update!(snow_depth_on: Date.current - 20)
      assert_not_includes ResortSummary.new(resort).snow_report_today, "on the ground"
    end
  end

  test "next snow day uses the 1 inch threshold" do
    assert_equal Date.current + 2, @vail.next_snow_day.forecast_date
  end

  test "no-snow resort says so plainly" do
    summary = ResortSummary.new(resorts(:alyeska))
    assert_includes summary.answer, "no new snow in the forecast"
    assert_includes summary.next_snow_answer, "No day with 1 inch or more"
  end

  test "14-day total includes days 8 to 14 and the answer flags low confidence" do
    assert_in_delta 36.5, @vail.total_14
    assert_includes @vail.fourteen_day_answer, "low-confidence"
  end

  test "faqs include state comparison only when peers exist" do
    assert @vail.faqs.any? { |f| f[:question].include?("other Colorado ski resorts") }
    assert_not ResortSummary.new(resorts(:alyeska)).faqs.any? { |f| f[:question].include?("compare") }
  end
end

class SizeChartTest < ActiveSupport::TestCase
  test "snowboard length for 5'9 all-mountain is chin to nose" do
    range = SizeChart.snowboard_length(height_cm: SizeChart.cm(5, 9))
    assert_equal 148..156, range
  end

  test "ski length scales with ability and terrain" do
    h = SizeChart.cm(5, 9)
    assert SizeChart.ski_length(height_cm: h, ability: "beginner").first < SizeChart.ski_length(height_cm: h, ability: "expert").first
    assert SizeChart.ski_length(height_cm: h, style: "powder").first > SizeChart.ski_length(height_cm: h).first
  end

  test "wide board from men's 11" do
    assert_equal "Wide (W)", SizeChart.board_width(11)
    assert_equal "Regular", SizeChart.board_width(9)
  end
end
