require "test_helper"
require "minitest/mock"

class SnowPlacesTest < ActionDispatch::IntegrationTest
  DAYS = (-2..6).map { |i| PlaceForecast::Day.new(date: Date.current + i, inches: i == 1 ? 9.0 : 1.0, high_f: 25, low_f: 18, wind_mph: 12, code: 73) }
  MEASURED = { depth: 40, on: Date.current - 1, since: Date.current - 8, was: 26 }

  test "Thompson Pass page shows forecast, measured depth, records and FAQ" do
    PlaceForecast.stub(:for, DAYS) do
      SnowPlace.stub_any_instance_measured(MEASURED) { get "/thompson-pass-snow-forecast" }
    end
    assert_response :success
    assert_select "h1", text: /Thompson Pass weather, snow forecast and webcams/
    assert_select ".tldr", text: /15\.0" of snow is forecast/; assert_select ".tldr", text: /40 inches of snow on the ground/
    assert_includes response.body, "974.1 inches"
    assert_select "script[type='application/ld+json']", text: /How much snow does Thompson Pass get a year/
    assert_select "a[href='/snowmobile-rentals/valdez']"
  end

  test "page still renders when the forecast and station are down" do
    PlaceForecast.stub(:for, nil) do
      SnowPlace.stub_any_instance_measured(nil) { get "/thompson-pass-snow-forecast" }
    end
    assert_response :success
    assert_includes response.body, "The forecast is updating"
  end

  test "Valdez snowmobile page links the pass forecast and sitemap lists it" do
    get "/snowmobile-rentals/valdez"
    assert_select "a[href='/thompson-pass-snow-forecast']"
    # Black Ops Valdez only runs guided trips (owner's request 12/6): no rental wording in the title or H1.
    assert_select "h1", text: "Guided snowmobile tours and sled skiing in Valdez"
    assert_select "title", text: /\AGuided Snowmobile Tours and Sled Skiing in Valdez/
    assert_includes response.body, "Can you rent a snowmobile in Valdez?"
    get "/snowmobile-rentals/jackson-hole"
    assert_select "h1", text: /\ASnowmobile rentals in /
    assert_includes SitePages.all_paths, "/thompson-pass-snow-forecast"
  end

  test "every pass page renders with its road link and nearby resorts" do
    PlaceForecast.stub(:for, DAYS) do
      SnowPlace.stub_any_instance_measured(MEASURED) do
        SnowPlace.all.each do |pl|
          get pl.path
          assert_response :success, pl.slug
          assert_select "h1", text: /#{pl.name} weather(, snow forecast and webcams| and snow forecast)/
          if pl.webcams?
            assert_select "#webcams"
            assert_select "a[href='#{pl.webcams_page}']" if pl.webcams_page
            pl.cams.each { |c| assert_select "img[src='#{c["image"]}'][loading=lazy]" }
            assert_match "Is there a webcam at", response.body
          end
          assert_select "a[href='#{pl.road_conditions_url}']"
          pl.resorts.each { |r| assert_select "a[href='/resorts/#{r.slug}']" }
          assert_no_match(/Alaska 511/, response.body) unless pl.slug == "thompson-pass"
        end
      end
    end
  end

  test "resort weather page links its pass" do
    get "/resorts/vail/weather"
    assert_select "a[href='/vail-pass-snow-forecast']"
  end

  test "mountain pass hub ranks every pass and links state conditions" do
    PlaceForecast.stub(:for, DAYS) { get "/mountain-pass-weather" }
    assert_response :success
    SnowPlace.all.each { |pl| assert_select "a[href='#{pl.path}']" }
    assert_select "a[href='https://wsdot.com/travel/real-time/mountainpasses/snoqualmie']"
    assert_select "script[type='application/ld+json']", text: /Where do I check Washington mountain pass conditions/
    assert_select "footer a[href='/mountain-pass-weather']"
  end

  test "unknown places are not routed" do
    get "/nowhere-snow-forecast"
    assert_response :not_found
  end
end

class SnowPlace
  def self.stub_any_instance_measured(value)
    original = instance_method(:measured)
    define_method(:measured) { value }
    yield
  ensure
    define_method(:measured, original)
  end
end
