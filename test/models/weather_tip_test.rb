require "test_helper"

class WeatherTipTest < ActiveSupport::TestCase
  D = WeatherTip::Day
  def day(n, **kw) = D.new(date: Date.current + n, low_f: 25, wind_mph: 10, inches: 0, **kw)

  test "coldest day wins and names the day and temperature" do
    tip = WeatherTip.for([ day(1, low_f: 8, inches: 12), day(2, low_f: 2) ])
    assert_equal "heated socks", tip.link_text
    assert_includes tip.lead, "2°F"
    assert_includes tip.lead, (Date.current + 2).strftime("%A")
  end

  test "big snow day when it isn't very cold" do
    tip = WeatherTip.for([ day(0, inches: 7.6), day(3, inches: 3) ])
    assert_equal "low-light goggle lens", tip.link_text
    assert_includes tip.lead, "Today could bring 8\""
  end

  test "wind, then nothing on a mild calm week" do
    assert_equal "neck gaiter", WeatherTip.for([ day(1, wind_mph: 41) ]).link_text
    assert_nil WeatherTip.for([ day(1), day(2) ])
    assert_nil WeatherTip.for([])
  end
end
