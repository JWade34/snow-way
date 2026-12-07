require "test_helper"
require "minitest/mock"

class PlaceWidgetTest < ActionDispatch::IntegrationTest
  DAYS = (-2..6).map { |i| PlaceForecast::Day.new(date: Date.current + i, inches: i == 1 ? 8.0 : 1.0) }

  test "place widget shows the 7-day total and credits the SnowWay page" do
    PlaceForecast.stub(:for, DAYS) do
      get embed_place_path(lat: "61.1294", lon: "-145.7334", name: "Thompson Pass, Valdez", link: "/snowmobile-rentals/valdez")
    end
    assert_response :success
    assert_nil response.headers["X-Frame-Options"]
    assert_select "a[href='https://snowway.app/snowmobile-rentals/valdez']", text: "SnowWay"
    assert_includes response.body, "Thompson Pass, Valdez"
    assert_includes response.body, "Last 48 hours"
  end

  test "bad coordinates are not found and odd links fall back to the map" do
    get embed_place_path(lat: "abc", lon: "1")
    assert_response :not_found
    PlaceForecast.stub(:for, nil) do
      get embed_place_path(lat: "40", lon: "-105", link: "https://evil.example")
    end
    assert_response :success
    assert_select "a[href='https://snowway.app/snow-forecast-map']"
  end

  test "widget page offers the any-place builder" do
    get widget_path
    assert_select "[data-controller='place-widget']"
  end
end
