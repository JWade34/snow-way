require "test_helper"

class WeekendForecastTest < ActiveSupport::TestCase
  test "Monday to Thursday covers the coming weekend, Friday to Sunday the current one" do
    assert_equal [ Date.new(2026, 12, 4), Date.new(2026, 12, 6) ], WeekendForecast.new(Date.new(2026, 11, 30)).days.values_at(0, 2) # Monday
    assert_equal Date.new(2026, 12, 4), WeekendForecast.new(Date.new(2026, 12, 3)).days.first # Thursday
    assert_equal Date.new(2026, 12, 4), WeekendForecast.new(Date.new(2026, 12, 4)).days.first # Friday
    assert_equal Date.new(2026, 12, 11), WeekendForecast.new(Date.new(2026, 12, 6)).days.first # Sunday: next weekend
    assert_equal Date.new(2026, 12, 4), WeekendForecast.new(Date.new(2026, 12, 5)).days.first # Saturday
    assert_equal "Dec 4-6", WeekendForecast.new(Date.new(2026, 12, 4)).label
    assert_equal "Jan 29-31", WeekendForecast.new(Date.new(2027, 1, 28)).label
    assert_equal "Apr 30-May 2", WeekendForecast.new(Date.new(2027, 4, 30)).label
  end

  test "adds up Friday through Sunday and leads the answer with the top resort" do
    w = WeekendForecast.new
    SnowForecast.where(resort: resorts(:vail, :breckenridge)).delete_all
    SnowForecast.create!(resort: resorts(:vail), forecast_date: w.days[0], snowfall_inches: 2)
    SnowForecast.create!(resort: resorts(:vail), forecast_date: w.days[1], snowfall_inches: 3.5)
    SnowForecast.create!(resort: resorts(:vail), forecast_date: w.days[2] + 1, snowfall_inches: 20) # Monday doesn't count
    SnowForecast.create!(resort: resorts(:breckenridge), forecast_date: w.days[2], snowfall_inches: 1)
    w = WeekendForecast.new
    assert_equal 5.5, w.total(resorts(:vail))
    assert_equal resorts(:vail), w.top
    assert_includes w.answer, "Vail in Colorado leads SnowWay's weekend ski forecast with 5.5 inches"
    assert_includes w.answer, "followed by"
  end
end
