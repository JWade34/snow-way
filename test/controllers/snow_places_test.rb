require "test_helper"
require "minitest/mock"

class SnowPlacesTest < ActionDispatch::IntegrationTest
  DAYS = (-2..6).map { |i| PlaceForecast::Day.new(date: Date.current + i, inches: i == 1 ? 9.0 : 1.0, high_f: 25, low_f: 18, wind_mph: 12, code: 73) }
  MEASURED = { depth: 40, on: Date.current - 1, since: Date.current - 8, was: 26 }
  UTC_TODAY = Time.now.utc.to_date
  DETAIL = PlaceForecast::Detail.new(
    days: (-2..13).map { |i| PlaceForecast::DetailDay.new(date: UTC_TODAY + i, inches: i == 1 ? 2.5 : (i == 10 ? 4.0 : 0.0), high_f: 31, low_f: 22, wind_mph: 9, code: i == 1 ? 73 : 3, chance: i == 1 ? 90 : 10, precip_in: i == 1 ? 0.3 : 0.0) },
    hours: (0..59).map { |i| t = Time.now.utc.beginning_of_hour + i * 3600; PlaceForecast::Hour.new(at: t.to_i, time: t.strftime("%Y-%m-%dT%H:00"), temp_f: 28, snow_in: i.between?(30, 33) ? 0.4 : 0.0, precip_in: 0.0, chance: 40, code: 3) },
    utc_offset: 0)

  def with_forecasts(&block)
    PlaceForecast.stub(:for, DAYS) { PlaceForecast.stub(:detailed, DETAIL) { SnowPlace.stub_any_instance_measured(MEASURED, &block) } }
  end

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
    # Powder Calendar box right after the short answer, storm alert box lower down.
    assert_select ".tldr + aside[data-placement=calendar_cta]"
    assert_select "section#alert-form"
  end

  test "a place with a nearby resort leads with that resort's storm alert and keeps the calendar box lower down" do
    sugar = Resort.create!(name: "Sugar Bowl", slug: "sugar-bowl", latitude: 39.30, longitude: -120.33, state_province: "California", country: "USA", nearest_airport_code: "RNO")
    PlaceForecast.stub(:for, DAYS) do
      SnowPlace.stub_any_instance_measured(MEASURED) { get "/donner-pass-snow-forecast" }
    end
    assert_response :success
    assert_select ".tldr + section#alert-form h2", text: "Get a Donner Pass storm alert"
    assert_select "section#alert-form", count: 1
    assert_select "section#alert-form input[name='subscriber[resort_id]'][value='#{sugar.id}']"
    assert_select "section#alert-form", text: /forecast at Sugar Bowl, the ski resort near Donner Pass/
    assert_select "aside[data-placement=calendar_cta]", count: 1
    assert_select ".tldr + aside[data-placement=calendar_cta]", count: 0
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
        SnowPlace.all.reject(&:city?).each do |pl|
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

  test "city page answers this week and tomorrow, with hourly, outlook, nearest resorts and schema" do
    with_forecasts { get "/nyc-snow-forecast" }
    assert_response :success
    assert_select "title", text: "NYC Snow Forecast: Will It Snow This Week? | SnowWay"
    assert_select "h1", text: "NYC snow forecast: will it snow this week?"
    assert_select ".tldr", text: /Will it snow in New York City this week\? Yes\. About 2\.5" of snow/
    assert_select ".tldr", text: /Will it snow tomorrow in New York City\? Yes\. About 2\.5"/
    assert_select "meta[name=description][content^='Will it snow in New York City this week? About 2.5\" of snow']"
    assert_select "details#hourly summary", text: /Snow in 4 of the next/
    assert_select "#outlook", text: /8 to 14 day outlook/
    assert_includes response.body, "Less reliable."
    assert_select "#ski", text: "Nearest ski resorts and their snow"
    assert_select "a[href^='/resorts/']", minimum: 1
    assert_select "aside[data-placement=inline_signup]"
    assert_select "a[href='/ski-resorts-near/new-york-city']"
    assert_select "a[href='/boston-snow-forecast']"
    ld = response.body.scan(%r{<script type="application/ld\+json">(.*?)</script>}m).flatten.join
    %w[WebPage dateModified GeoCoordinates BreadcrumbList FAQPage].each { |t| assert_includes ld, t }
    [ "Will it snow tomorrow in New York City?", "How much snow will New York City get this weekend?", "When is the next snow in New York City?", "What is the nearest ski resort to New York City with snow?" ].each { |q| assert_includes ld, q }
  end

  test "every city page renders, with and without forecast data" do
    with_forecasts do
      SnowPlace.cities.each do |pl|
        get pl.path
        assert_response :success, pl.slug
        assert_select "h1", text: "#{pl.short_name} snow forecast: will it snow this week?"
      end
    end
    assert_equal 20, SnowPlace.cities.size
    PlaceForecast.stub(:detailed, nil) { get "/boston-snow-forecast" }
    assert_response :success
    assert_includes response.body, "forecast is updating"
    assert_select "details#hourly", count: 0
  end

  test "city hub links every city and pass hub links the cities" do
    with_forecasts { get "/city-snow-forecasts" }
    assert_response :success
    SnowPlace.cities.each { |pl| assert_select "a[href='#{pl.path}']" }
    assert_select "script[type='application/ld+json']", text: /Will it snow tomorrow\?/
    # 2026-12-15 prune: city pages and their hub stay live but out of Google.
    assert_select "meta[name=robots][content='noindex, follow']"
    refute_includes SitePages.all_paths, "/city-snow-forecasts"
    refute_includes SitePages.all_paths, "/dc-snow-forecast"
    with_forecasts { get "/mountain-pass-weather" }
    assert_select "a[href='/city-snow-forecasts']"
    get "/llms.txt"
    assert_includes response.body, "https://snowway.app/city-snow-forecasts"
  end

  test "weather towns lead with weather and add hourly and 14-day; passes do not" do
    with_forecasts { get "/big-bear-snow-forecast" }
    assert_select "title", text: /\ABig Bear Weather: Snow Forecast/
    assert_select "meta[name=description][content^='Big Bear weather today: high 31°F, low 22°F']"
    assert_select "script[type='application/ld+json']", text: /What's the weather in Big Bear this weekend/
    assert_select "details#hourly"
    assert_select "#outlook"
    with_forecasts { get "/donner-pass-snow-forecast" }
    assert_select "title", text: /\ADonner Pass Weather, Snow Forecast/
    assert_select "details#hourly", count: 0
    assert_select "#outlook", count: 0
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
