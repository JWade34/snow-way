require "test_helper"

class PlansTest < ActionDispatch::IntegrationTest
  test "holiday weekends follow the calendar" do
    keys = TripPlanner.date_options(Date.new(2026, 12, 1)).to_h { |o| [ o.key, [ o.starts_on, o.ends_on ] ] }
    assert_equal [ Date.new(2027, 1, 16), Date.new(2027, 1, 18) ], keys["mlk"]
    assert_equal [ Date.new(2027, 2, 13), Date.new(2027, 2, 15) ], keys["presidents"]
    assert_equal [ Date.new(2026, 12, 4), Date.new(2026, 12, 6) ], keys["this-weekend"]
  end

  test "the planner shows weekends and ranks resorts" do
    get plan_path
    assert_response :success
    assert_select "h1", "Plan a trip"
    assert_select "nav[aria-label=When] a", minimum: 2
    assert_select "nav[aria-label=?] a", "Who's going", text: "Just me"
  end

  test "far-out weekends say they rank by measured powder-day odds, not a made-up forecast" do
    get plan_path(when: "presidents")
    assert_response :success
    assert_no_match(/forecast for those dates/, response.body)
  end

  test "starting a trip with no crew makes one, says you're in, and opens the trip" do
    vail = resorts(:vail)
    assert_difference -> { Crew.count } => 1, -> { Trip.count } => 1, -> { TripRsvp.count } => 1 do
      post plan_trip_path, params: { resort: vail.slug, starts_on: Date.current + 3, ends_on: Date.current + 5, member_name: "Justin", pass: "epic" }
    end
    trip = Trip.last
    assert_equal "Vail trip", trip.crew.name
    assert_equal "Justin", trip.created_by.name
    assert_redirected_to trip_page_path(trip.token, created: 1)
    follow_redirect!
    assert_select "[role=status]", /Your trip is ready/
    assert_select "button[data-share-target=native]", /Invite the crew/
  end

  test "starting a trip for your crew uses that crew" do
    post "/crew", params: { name: "Red Shred", member_name: "Justin", pass: "ikon" }
    crew = Crew.last
    get plan_path
    assert_select "nav[aria-label=?] a", "Who's going", text: /Red Shred/
    assert_no_difference -> { Crew.count } do
      post plan_trip_path, params: { resort: resorts(:vail).slug, starts_on: Date.current + 3, ends_on: Date.current + 5, crew: crew.token }
    end
    assert_equal crew, Trip.last.crew
  end

  test "bad dates send you back to the planner" do
    post plan_trip_path, params: { resort: resorts(:vail).slug, starts_on: "nope", ends_on: "" }
    assert_redirected_to plan_path
  end

  test "the app's Plan tab shows your upcoming trips, then the planner" do
    app = { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    post plan_trip_path, params: { resort: resorts(:vail).slug, starts_on: Date.current + 3, ends_on: Date.current + 5, member_name: "Justin" }
    trip = Trip.last
    get guides_path, headers: app
    assert_select "#your-trips"
    assert_select "a[href=?]", trip_page_path(trip.token), text: /Vail/
    assert_select "a[href=?]", plan_path, text: /Plan a trip/
    get plan_path, headers: app
    assert_select "nav[aria-label=App] a[aria-current=page]", text: /Plan/
  end
end
