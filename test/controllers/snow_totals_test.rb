require "test_helper"

class SnowTotalsTest < ActionDispatch::IntegrationTest
  test "ranks resorts by measured new snow and leaves stale readings out" do
    resorts(:vail).update_columns(measured_12h_in: 6, measured_24h_in: 7, measured_48h_in: 9, measured_at: 1.hour.ago)
    get "/snow-totals"
    assert_response :success
    assert_includes response.body, "Vail has the most new snow"
    assert_select "table tbody tr", 1

    resorts(:vail).update_columns(measured_at: 9.hours.ago)
    get "/colorado-snow-totals"
    assert_response :success
    assert_select "caption", text: /by measured new snow/, count: 0
    assert_select "#no-station ~ div table tbody tr th a", text: "Vail"
  end

  test "regional page lists resorts with no station and their estimated snow" do
    resorts(:vail).update_columns(measured_12h_in: 6, measured_24h_in: 7, measured_48h_in: 9, measured_at: 1.hour.ago)
    SnowForecast.create!(resort: resorts(:breckenridge), forecast_date: Date.current + 1, snowfall_inches: 12.0)
    get "/colorado-snow-totals"
    assert_response :success
    assert_select "table", 2
    assert_select "#no-station"
    assert_select "table tbody tr th a", text: "Breckenridge"
    assert_includes response.body, "No station yet at Breckenridge"
    assert_includes response.body, "This page lists them separately"
  end

  test "unknown regions 404" do
    get "/nowhere-snow-totals"
    assert_response :not_found
  end
end
