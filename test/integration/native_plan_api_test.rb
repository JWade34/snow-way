require "test_helper"

# The feeds behind the native Plan and Alerts tabs (2.0): the trip planner, this phone's trips, the guide list,
# and the notification inbox read from native code.
class NativePlanApiTest < ActionDispatch::IntegrationTest
  setup do
    @vail = resorts(:vail)
    SnowForecast.where(forecast_date: Date.current..(Date.current + 14)).delete_all
  end

  test "the planner ranks resorts by the forecast for the chosen dates, like /plan" do
    starts = Date.current + 2
    @vail.snow_forecasts.create!(forecast_date: starts, snowfall_inches: 9)
    resorts(:breckenridge).snow_forecasts.create!(forecast_date: starts, snowfall_inches: 4)
    get "/api/app/plan", params: { starts_on: starts.iso8601, ends_on: (starts + 1).iso8601, places: 1 }
    body = response.parsed_body
    assert_equal "custom", body["when"]["key"]
    assert body["forecast"]
    assert_equal %w[vail breckenridge], body["picks"].first(2).map { |p| p["slug"] }
    assert_equal 9, body["picks"].first["value"]
    assert_equal "forecast", body["picks"].first["kind"]
    assert_includes body["places"], "Colorado"
    assert body["date_options"].any?
  end

  test "a typed resort leads as your pick, and a miss says so" do
    get "/api/app/plan", params: { where: "Vail" }
    body = response.parsed_body
    assert_equal "Vail", body["where_label"]
    assert body["picks"].first["your_pick"]
    get "/api/app/plan", params: { where: "Narnia" }
    assert response.parsed_body["where_missed"]
  end

  test "bad dates fall back to the first date option" do
    get "/api/app/plan", params: { starts_on: "2001-01-01", ends_on: "nope" }
    assert_equal TripPlanner.date_options.first.key, response.parsed_body["when"]["key"]
  end

  test "trips lists this phone's upcoming crew trips by crew token" do
    post "/crew", params: { name: "Red Shred", member_name: "Justin", pass: "epic" }
    crew = Crew.last
    host = crew.members.first
    trip = crew.trips.create!(resort: @vail, starts_on: Date.current + 3, ends_on: Date.current + 5, created_by: host)
    trip.rsvps.create!(crew_member: host, status: "in")
    get "/api/app/trips", params: { tokens: "#{crew.token},bad!,zzzzzzzz" }
    rows = response.parsed_body["trips"]
    assert_equal 1, rows.size
    assert_equal [ "Vail", "Red Shred", "/trip/#{trip.token}", 1 ], rows.first.values_at("resort", "crew", "url", "going")
    get "/api/app/trips"
    assert_empty response.parsed_body["trips"]
  end

  test "guides lists the starters and every topic" do
    get "/api/app/guides"
    body = response.parsed_body
    assert_equal 4, body["starters"].size
    assert_equal GuideTopic.all.size, body["topics"].size
    assert body["topics"].all? { |t| t["path"].start_with?("/guides/") }
  end

  test "the native Alerts tab can read the notification inbox without a page token" do
    ActionController::Base.allow_forgery_protection = true
    endpoint = "a" * 64
    post "/app_notifications", params: { endpoint: }, as: :json, headers: { "X-SnowWay-Native" => "1" }
    assert_response :success
    assert_equal 0, response.parsed_body["unseen"]
    post "/app_notifications", params: { endpoint: }, as: :json
    assert_response :unprocessable_entity
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "Send to the crew from the app makes the trip and answers with the share text and a claim link" do
    ActionController::Base.allow_forgery_protection = true
    starts = Date.current + 3
    post "/plan", params: { resort: resorts(:vail).slug, starts_on: starts.iso8601, ends_on: (starts + 1).iso8601 },
                  headers: { "X-SnowWay-Native" => "1", "Accept" => "application/json", "User-Agent" => "SnowWay/2 SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    assert_response :success
    body = response.parsed_body
    trip = Trip.find_by(token: body["token"])
    assert_equal resorts(:vail), trip.resort
    assert_includes body["share_text"], "1 of us is in"
    assert_match %r{\A/crew/[a-z0-9]{8}/claim\?key=}, body["claim_path"]
  ensure
    ActionController::Base.allow_forgery_protection = false
  end
end
