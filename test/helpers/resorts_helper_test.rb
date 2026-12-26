require "test_helper"

class ResortsHelperTest < ActionView::TestCase
  test "US resorts get an NWS point forecast link and their state's road map" do
    resort = Resort.new(country: "USA", state_province: "California", latitude: 39.3349, longitude: -120.3474)
    assert_equal "https://forecast.weather.gov/MapClick.php?lat=39.3349&lon=-120.3474", nws_point_forecast_url(resort)
    assert_equal [ "Caltrans QuickMap", "https://quickmap.dot.ca.gov/" ], storm_road_map(resort)
  end

  test "states without a road map still get the weather link" do
    resort = Resort.new(country: "USA", state_province: "Vermont", latitude: 44.5, longitude: -72.8)
    assert nws_point_forecast_url(resort)
    assert_nil storm_road_map(resort)
  end

  test "resorts outside the US get neither" do
    resort = Resort.new(country: "Canada", state_province: "British Columbia", latitude: 50.1, longitude: -122.9)
    assert_nil nws_point_forecast_url(resort)
    assert_nil storm_road_map(resort)
  end
end
