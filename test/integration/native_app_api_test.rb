require "test_helper"
require "minitest/mock"

# The feed behind the native iPhone screens (Powder list and resort forecast).
class NativeAppApiTest < ActionDispatch::IntegrationTest
  test "powder list can include a daily bar for each of the next 7 days" do
    vail = resorts(:vail)
    vail.snow_forecasts.where(forecast_date: Resort.forecast_window(days: 14)).delete_all
    vail.snow_forecasts.create!(forecast_date: Date.current + 1, snowfall_inches: 6, snowfall_summit_inches: 9, temp_high_f: 28, temp_low_f: 12, weather_code: 73)
    get "/api/app/powder", params: { limit: 50, daily: 1 }
    row = response.parsed_body["resorts"].find { |r| r["slug"] == "vail" }
    assert_equal [ 0.0, 6.0, 0.0, 0.0, 0.0, 0.0, 0.0 ], row["daily_in"]
    assert_in_delta vail.latitude.to_f, row["lat"], 0.001, "the snow map places each resort"
    assert_in_delta vail.longitude.to_f, row["lng"], 0.001

    get "/api/app/resorts/vail/forecast"
    body = response.parsed_body
    assert_equal "Vail", body["name"]
    assert_equal 6, body["next_7_days_in"]
    day = body["days"].find { |d| d["date"] == (Date.current + 1).iso8601 }
    assert_equal 9.0, day["summit_in"]
    assert_equal 28, day["high_f"]
    assert_kind_of Array, body["passes"]
  end

  test "the forecast carries this week's gear, matched to the snow" do
    vail = resorts(:vail)
    vail.snow_forecasts.where(forecast_date: Resort.forecast_window(days: 14)).delete_all
    vail.snow_forecasts.create!(forecast_date: Date.current + 1, snowfall_inches: 12, temp_high_f: 30, temp_low_f: 20)
    get "/api/app/resorts/vail/forecast"
    gear = response.parsed_body["gear"]
    assert_equal "Storm coming: gear for a powder week", gear["sets"].first["title"]
    assert gear["sets"].first["items"].all? { |i| i["url"].start_with?("https://") }
    assert_equal "/guides/how-to-ski-powder", gear["sets"].first["guide"]["path"]
    assert_match "12 inches", gear["note"]
  end

  test "the forecast says when the next snow starts, from the hourly forecast" do
    vail = resorts(:vail)
    now = Time.current.beginning_of_hour
    hours = (0..5).map { |i| { "t" => "x", "at" => (now + i.hours).to_i, "snow_in" => i >= 3 ? 0.5 : 0.0 } }
    vail.update_columns(hourly_forecast: hours)
    get "/api/app/resorts/vail/forecast"
    assert_equal (now + 3.hours).to_i, Time.iso8601(response.parsed_body["snow_starts_at"]).to_i
    assert_equal false, response.parsed_body["snowing_now"]

    hours.first["snow_in"] = 1.0
    vail.update_columns(hourly_forecast: hours)
    assert_equal [ nil, true ], vail.reload.snow_start(now + 10.minutes)

    vail.update_columns(hourly_forecast: [ { "t" => "2026-12-04T10:00", "snow_in" => 3.0 } ]) # stored before Unix times
    assert_equal [ nil, false ], vail.reload.snow_start
  end

  test "the forecast has the snow report and the hours in 3-hour blocks for the native resort screen" do
    vail = resorts(:vail)
    now = Time.current.beginning_of_hour
    hours = (0..5).map { |i| { "t" => "2026-12-05T#{format("%02d", 8 + i)}:00", "at" => (now + i.hours).to_i, "temp_f" => 20 + i,
                              "snow_in" => i == 1 ? 0.4 : 0.1, "rain" => false, "code" => 73, "wind_mph" => 9 } }
    vail.update_columns(hourly_forecast: hours + [ { "t" => "old", "snow_in" => 1.0 } ])
    get "/api/app/resorts/vail/forecast"
    body = response.parsed_body
    assert_equal 2, body["hours"].size, "two whole blocks; the stray row without a time is left out"
    first = body["hours"].first
    assert_equal [ (now).to_i, "2026-12-05T08:00", 20, 0.6, false ], first.values_at("at", "t", "temp_f", "snow_in", "rain")
    assert first["sky"].present?
    report = body["report"]
    assert report.key?("last_24h_in")
    assert_equal vail.elevation_base, report["base_ft"]
  end

  test "native tab bar builds get the site without its own tab bar; older app builds keep it" do
    get "/crew/new", headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    assert_select "nav.app-tabs", false
    assert_select "html.native-tabs"
    get "/crew/new", headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    assert_select "nav.app-tabs"
  end

  test "crews feed lists the crews whose tokens the app sends, with the pick and invite text" do
    crew = Crew.create!(name: "Native Test", members_attributes: [ { member_token: SecureRandom.hex(16), name: "Sam", pass: "ikon" } ]) rescue nil
    crew ||= Crew.new(name: "Native Test").tap { |c| c.members.build(member_token: SecureRandom.hex(16), name: "Sam", pass: "ikon"); c.save! }
    get "/api/app/crews", params: { tokens: "#{crew.token},bad!,zzzzzzzz" }
    list = response.parsed_body["crews"]
    assert_equal [ "Native Test" ], list.map { |c| c["name"] }
    assert_equal [ { "name" => "Sam", "pass" => "Ikon" } ], list.first["members"]
    assert_match "snowway.app/crew/#{crew.token}", list.first["invite_text"]
  end

  test "native screens can turn alerts on and off with the native header" do
    token = "ab" * 32
    PushSubscription.stub(:platform_enabled?, true) do
      post "/push_subscriptions", params: { platform: "ios", resort_id: resorts(:vail).id, subscription: { endpoint: token } }, as: :json, headers: { "X-SnowWay-Native" => "1" }
      assert_response :created
      assert PushSubscription.exists?(endpoint: token, resort_id: resorts(:vail).id)
      delete "/push_subscriptions", params: { endpoint: token, resort_id: resorts(:vail).id }, as: :json, headers: { "X-SnowWay-Native" => "1" }
      assert_response :success
      refute PushSubscription.exists?(endpoint: token)
    end
  end

  test "the snow map can ask for more resorts than the list" do
    get "/api/app/powder", params: { limit: 500 }
    list = response.parsed_body["resorts"].size
    get "/api/app/powder", params: { limit: 500, map: 1 }
    assert_operator response.parsed_body["resorts"].size, :>=, list
    assert_operator response.parsed_body["resorts"].size, :<=, 200
  end

  test "far from the mountains, near me can list the closest resorts at any distance" do
    chicago = { lat: 41.88, lng: -87.63 }
    get "/api/app/powder", params: chicago.merge(miles: 25, limit: 5)
    assert_empty response.parsed_body["resorts"], "nothing within 25 miles of downtown Chicago"
    get "/api/app/powder", params: chicago.merge(nearest: 1, limit: 3)
    rows = response.parsed_body["resorts"]
    assert_operator rows.size, :>, 0
    assert_equal rows.map { |r| r["miles"] }.sort, rows.map { |r| r["miles"] }, "nearest first"
  end

  test "nearest picks the truly closest of two neighbors that round to the same mile" do
    # The tracker names your mountain from this: at Alta's Collins lift, Snowbird is also "1 mile" away.
    vail = resorts(:vail) # longitude -106.3742; a degree of longitude here is about 53 miles
    neighbor = Resort.create!(name: "Next Door", slug: "next-door", latitude: 39.6403, longitude: -106.3492, nearest_airport_code: "EGE")
    [ vail, neighbor ].each { |r| r.snow_forecasts.find_or_create_by!(forecast_date: Date.current + 1) { |f| f.snowfall_inches = r == vail ? 1 : 30 } }

    get "/api/app/powder", params: { lat: 39.6403, lng: -106.3642, nearest: 1, limit: 2 } # Vail 0.53 mi, Next Door 0.80 mi
    rows = response.parsed_body["resorts"]
    assert_equal [ 1, 1 ], rows.map { |r| r["miles"] }, "both round to one mile"
    assert_equal "vail", rows.first["slug"]

    get "/api/app/powder", params: { lat: 39.6403, lng: -106.3592, nearest: 1, limit: 2 } # Vail 0.80 mi, Next Door 0.53 mi
    assert_equal "next-door", response.parsed_body["resorts"].first["slug"]
  end

  test "a big storm comes with its lodging dates, the same as the places-to-stay page" do
    vail = resorts(:vail)
    vail.snow_forecasts.where(forecast_date: Resort.forecast_window(days: 14)).delete_all
    vail.snow_forecasts.create!(forecast_date: Date.current + 3, snowfall_inches: 14)
    vail.snow_forecasts.create!(forecast_date: Date.current + 4, snowfall_inches: 6)
    get "/api/app/resorts/vail/forecast"
    stay = response.parsed_body["storm_stay"]
    assert_equal (Date.current + 3).iso8601, stay["peak"]
    assert_equal (Date.current + 2).iso8601, stay["checkin"]
    assert_equal (Date.current + 5).iso8601, stay["checkout"]

    vail.snow_forecasts.where(forecast_date: Resort.forecast_window(days: 14)).delete_all
    get "/api/app/resorts/vail/forecast"
    assert_nil response.parsed_body["storm_stay"], "no storm, no storm card"
  end

  test "the app's feed says when the next refresh is due and answers 304 until the forecast changes" do
    get "/api/app/powder", params: { limit: 5 }
    assert_response :success
    etag = response.headers["ETag"]
    assert etag.present?
    assert Time.iso8601(response.headers["X-SnowWay-Next-Refresh"]) > Time.current

    get "/api/app/powder", params: { limit: 5 }, headers: { "If-None-Match" => etag }
    assert_response :not_modified
    assert response.body.blank?

    get "/api/app/powder", params: { limit: 6 }, headers: { "If-None-Match" => etag }
    assert_response :success, "a different question gets a full answer"

    SnowForecast.first.update_column(:updated_at, SnowForecast.maximum(:updated_at) + 1.minute) # a forecast refresh
    get "/api/app/powder", params: { limit: 5 }, headers: { "If-None-Match" => etag }
    assert_response :success, "new forecasts, new answer"
  end

  test "a new day is a new feed version, and the next check never waits past midnight" do
    travel_to Time.zone.parse("2026-12-10 23:30") do
      get "/api/app/powder", params: { limit: 5 }
      @etag = response.headers["ETag"]
      assert Time.iso8601(response.headers["X-SnowWay-Next-Refresh"]) <= Time.zone.parse("2026-12-11 00:01")
    end
    travel_to Time.zone.parse("2026-12-11 00:05") do
      get "/api/app/powder", params: { limit: 5 }, headers: { "If-None-Match" => @etag }
      assert_response :success
    end
  end

  test "resort map serves the lifts and named runs from OpenStreetMap" do
    get "/api/app/resorts/vail/map"
    assert_response :success
    body = response.parsed_body
    assert_operator body["lifts"].size, :>, 10
    assert_operator body["runs"].size, :>, 100
    assert body["runs"].any? { |r| r["name"] == "Riva Ridge" }, "Vail's runs keep their names"
    assert body["runs"].all? { |r| r["points"].size >= 2 && r["points"].first.size == 2 }
    assert_match(/OpenStreetMap/, body["source"])
    assert_match(/max-age=86400/, response.headers["Cache-Control"])
  end

  test "resort map is a 404 for unknown or unsafe slugs" do
    get "/api/app/resorts/nowhere-at-all/map"
    assert_response :not_found
    get "/api/app/resorts/..%2Fresorts/map"
    assert_response :not_found
  end
end
