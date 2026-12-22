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
    assert body["picks"].first["airport_name"].present?
    assert_includes body["places"], "Colorado"
    colorado = body["place_resorts"].find { |g| g["state"] == "Colorado" }
    assert_includes colorado["resorts"].map { |r| r["slug"] }, "vail"
    assert_equal colorado["resorts"].map { |r| r["name"] }.sort, colorado["resorts"].map { |r| r["name"] }
    assert body["date_options"].any?
  end

  test "nearby=1 lists the resorts closest to the phone, closest first, for Where are you headed" do
    get "/api/app/plan", params: { nearby: 1, lat: @vail.latitude, lng: @vail.longitude }
    nearby = response.parsed_body["nearby"]
    assert_equal "vail", nearby.first["slug"]
    assert_equal 0, nearby.first["miles"]
    assert_equal nearby.map { |r| r["miles"] }.sort, nearby.map { |r| r["miles"] }
    get "/api/app/plan", params: { lat: @vail.latitude, lng: @vail.longitude }
    assert_nil response.parsed_body["nearby"]
    assert_match %r{\A/guides/(best-heated-socks|gifts-for-skiers)\z}, response.parsed_body["gear_path"]
  end

  test "picks are open resorts in season, and the same snow ranks the closest first" do
    travel_to Date.new(2026, 12, 10) do
      starts = Date.current + 2
      alyeska = resorts(:alyeska)
      far_south = Resort.create!(name: "Cerro Test", slug: "cerro-test", state_province: "Tierra del Fuego", country: "Argentina",
                                 latitude: -54.7, longitude: -68.0, nearest_airport_code: "USH", opening_status: "opened", opening_date: Date.new(2026, 6, 15))
      # Fixture forecasts are dated from the real today, which can land inside this trip; start clean.
      SnowForecast.where(resort: [ @vail, alyeska ]).delete_all
      [ @vail, alyeska, far_south ].each { |r| r.snow_forecasts.create!(forecast_date: starts, snowfall_inches: 6) }
      @vail.update!(opening_status: "opened", opening_date: Date.new(2026, 11, 20))
      alyeska.update!(opening_status: "opened", opening_date: Date.new(2026, 11, 28))
      later = resorts(:breckenridge)
      later.update!(opening_status: "scheduled", opening_date: starts + 5)
      later.snow_forecasts.create!(forecast_date: starts, snowfall_inches: 20)

      params = { starts_on: starts.iso8601, ends_on: (starts + 1).iso8601 }
      get "/api/app/plan", params: params.merge(lat: 39.7, lng: -105.0) # Denver
      slugs = response.parsed_body["picks"].map { |p| p["slug"] }
      assert_equal %w[vail alyeska], slugs.first(2), "same snow: the closer one first"
      assert_not_includes slugs, "cerro-test", "the other hemisphere's summer"
      assert_not_includes slugs, later.slug, "opens after the trip starts"

      get "/api/app/plan", params: params.merge(lat: 61.2, lng: -149.9) # Anchorage
      assert_equal "alyeska", response.parsed_body["picks"].first["slug"]
    end
  end

  test "resort search carries coordinates, for picking a place on Near me" do
    get "/api/app/resorts", params: { q: "Vail" }
    vail = response.parsed_body["resorts"].find { |r| r["slug"] == "vail" }
    assert_in_delta @vail.latitude.to_f, vail["lat"], 0.001
    assert_in_delta @vail.longitude.to_f, vail["lng"], 0.001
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
    assert body["share_text"].start_with?("Ski trip: Vail"), body["share_text"]
    assert body["share_text"].end_with?("You in?")
    assert_match %r{\A/crew/[a-z0-9]{8}/claim\?key=}, body["claim_path"]
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "the app's trip screen gets the trip as data, answers Maybe, and the maker can cancel" do
    native = { "X-SnowWay-Native" => "1", "Accept" => "application/json", "User-Agent" => "SnowWay/2 SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    starts = Date.current + 3
    post "/plan", params: { resort: resorts(:vail).slug, starts_on: starts.iso8601, ends_on: (starts + 1).iso8601 }, headers: native
    token = response.parsed_body["token"]

    get "/trip/#{token}", headers: { "Accept" => "application/json" }
    body = response.parsed_body
    assert_equal "in", body["status"]
    assert body["creator"]
    assert_equal 1, body["going"].size
    assert body["going_me"], "the maker is the one who's in, so the app can say You"
    assert_equal [], body["going_others"]
    assert_match %r{\A/resorts/vail/stay\?checkin=#{starts.iso8601}}, body["stay_path"]

    post "/trip/#{token}/rsvp", params: { status: "maybe" }, headers: native
    assert_equal true, response.parsed_body["ok"]
    get "/trip/#{token}", headers: { "Accept" => "application/json" }
    assert_equal "maybe", response.parsed_body["status"]
    assert_not response.parsed_body["going_me"]
    assert_equal 0, response.parsed_body["going_unnamed"]

    delete "/trip/#{token}", headers: native
    assert_equal true, response.parsed_body["ok"]
    assert_nil Trip.find_by(token: token)
  end

  test "sending the same trip to the same crew twice opens the first trip instead of making a copy" do
    native = { "X-SnowWay-Native" => "1", "Accept" => "application/json", "User-Agent" => "SnowWay/2 SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    starts = Date.current + 3
    trip = { resort: resorts(:vail).slug, starts_on: starts.iso8601, ends_on: (starts + 1).iso8601 }
    post "/plan", params: trip, headers: native
    first, crew = response.parsed_body.values_at("token", "crew_token")
    assert_no_difference("Trip.count") do
      post "/plan", params: trip.merge(crew: crew), headers: native
    end
    assert_equal first, response.parsed_body["token"]
  end

  test "trip answers from someone new to the crew come back with a claim link, and failures are real errors" do
    native = { "X-SnowWay-Native" => "1", "Accept" => "application/json", "User-Agent" => "SnowWay/2 SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    starts = Date.current + 3
    post "/plan", params: { resort: resorts(:vail).slug, starts_on: starts.iso8601, ends_on: (starts + 1).iso8601 }, headers: native
    token = response.parsed_body["token"]
    cookies.to_hash.keys.each { |k| cookies.delete(k) } # a friend's phone

    post "/trip/#{token}/rsvp", params: { status: "in" }, headers: native
    assert_match %r{/claim\?key=}, response.parsed_body["claim_path"]
    post "/trip/#{token}/rsvp", params: { status: "nope" }, headers: native
    assert_response :unprocessable_entity
    delete "/trip/#{token}", headers: native
    assert_response :forbidden, "only the maker cancels"
  end

  test "trips can't start in the past" do
    post "/plan", params: { resort: resorts(:vail).slug, starts_on: (Date.current - 3).iso8601, ends_on: (Date.current - 2).iso8601 },
                  headers: { "X-SnowWay-Native" => "1", "Accept" => "application/json" }
    assert_response :unprocessable_entity
  end

  test "the app's Who's coming step asks the maker's name once, and the invite then leads with it" do
    native = { "X-SnowWay-Native" => "1", "Accept" => "application/json", "User-Agent" => "SnowWay/2 SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    starts = Date.current + 3
    post "/plan", params: { resort: resorts(:vail).slug, starts_on: starts.iso8601, ends_on: (starts + 1).iso8601 }, headers: native
    made = response.parsed_body
    assert made["ask_name"]
    get "/trip/#{made["token"]}", headers: { "Accept" => "application/json" }
    assert response.parsed_body["ask_name"]

    post "/trip/#{made["token"]}/name", params: { member_name: "Alex" }, headers: native
    saved = response.parsed_body
    assert_equal "Alex", saved["name"]
    assert_match(/\AAlex wants to ski Vail/, saved["share_text"])
    get "/trip/#{made["token"]}", headers: { "Accept" => "application/json" }
    assert_not response.parsed_body["ask_name"]
  end

  test "the app's crew screen gets the one-tap weekend trip, and solo while it's a crew of one" do
    native = { "X-SnowWay-Native" => "1", "Accept" => "application/json", "User-Agent" => "SnowWay/2 SnowWayApp/1.0 (iOS) SnowWayTabs/1" }
    post "/crew", params: { name: "Ridge", member_name: "Jo", pass: "epic", resort_slug: resorts(:vail).slug }, headers: native
    token = Crew.last.token
    get "/crew/#{token}", headers: { "Accept" => "application/json" }
    body = response.parsed_body
    assert body["solo"]
    weekend = TripPlanner.date_options.first
    assert_equal "vail", body.dig("start_trip", "resort", "slug")
    assert_equal weekend.starts_on.iso8601, body.dig("start_trip", "starts_on")
    assert_equal 2, body.dig("start_trip", "rooms_for")

    post "/plan", params: { resort: "vail", starts_on: body.dig("start_trip", "starts_on"), ends_on: body.dig("start_trip", "ends_on"), crew: token }, headers: native
    assert_response :success
    get "/crew/#{token}", headers: { "Accept" => "application/json" }
    assert_nil response.parsed_body["start_trip"], "a trip coming up replaces the offer"
  end
end

