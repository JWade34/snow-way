require "test_helper"
require "minitest/mock"
require_relative "snow_places_test"

class HighwaysTest < ActionDispatch::IntegrationTest
  DAYS = (-2..6).map { |i| PlaceForecast::Day.new(date: Date.current + i, inches: i == 1 ? 9.0 : 1.0, high_f: 25, low_f: 18, wind_mph: 12, code: 73) }

  test "every highway page lists its places with forecasts, state links and FAQ" do
    PlaceForecast.stub(:for, DAYS) do
      SnowPlace.stub_any_instance_measured(nil) do
        Highway.all.each do |hw|
          get hw.path
          assert_response :success, hw.slug
          assert_select "h1", text: /#{Regexp.escape(hw.title_name)} road conditions and snow forecast/
          assert hw.stops.size >= 2, "#{hw.slug} needs 2+ places"
          hw.stops.each { |s| assert_select "a[href='#{s.place.path}']" }
          hw.states.each { |st| assert_select "a[href='#{st["url"]}']" }
          assert_select "script[type='application/ld+json']", text: /FAQPage/
        end
      end
    end
  end

  test "pass pages, the hub, sitemap and llms.txt link the highways" do
    PlaceForecast.stub(:for, DAYS) do
      SnowPlace.stub_any_instance_measured(nil) do
        get "/donner-pass-snow-forecast"
        assert_select "a[href='/i-80-road-conditions']"
        get "/mountain-pass-weather"
        Highway.all.each { |hw| assert_select "a[href='#{hw.path}']" }
      end
    end
    get "/sitemap-all.xml"
    assert_includes response.body, "/i-80-road-conditions"
    get "/llms.txt"
    assert_includes response.body, "/i-90-road-conditions"
  end

  test "unknown highways are not routed" do
    get "/i-999-road-conditions"
    assert_response :not_found
  end
end
