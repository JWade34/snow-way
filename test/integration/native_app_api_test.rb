require "test_helper"

# The feed behind the native iPhone screens (Powder list and resort forecast).
class NativeAppApiTest < ActionDispatch::IntegrationTest
  test "powder list can include a daily bar for each of the next 7 days" do
    vail = resorts(:vail)
    vail.snow_forecasts.where(forecast_date: Resort.forecast_window(days: 14)).delete_all
    vail.snow_forecasts.create!(forecast_date: Date.current + 1, snowfall_inches: 6, snowfall_summit_inches: 9, temp_high_f: 28, temp_low_f: 12, weather_code: 73)
    get "/api/app/powder", params: { limit: 50, daily: 1 }
    row = response.parsed_body["resorts"].find { |r| r["slug"] == "vail" }
    assert_equal [ 0.0, 6.0, 0.0, 0.0, 0.0, 0.0, 0.0 ], row["daily_in"]

    get "/api/app/resorts/vail/forecast"
    body = response.parsed_body
    assert_equal "Vail", body["name"]
    assert_equal 6, body["next_7_days_in"]
    day = body["days"].find { |d| d["date"] == (Date.current + 1).iso8601 }
    assert_equal 9.0, day["summit_in"]
    assert_equal 28, day["high_f"]
    assert_kind_of Array, body["passes"]
  end

  test "native tab bar builds get the site without its own tab bar; older app builds keep it" do
    get "/crew/new", headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    assert_select "nav.app-tabs", false
    assert_select "html.native-tabs"
    get "/crew/new", headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    assert_select "nav.app-tabs"
  end
end
