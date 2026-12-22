require "test_helper"

class TripsTest < ActionDispatch::IntegrationTest
  setup do
    @vail = resorts(:vail)
    post "/crew", params: { name: "Red Shred", member_name: "Justin", pass: "epic" }
    @crew = Crew.last
    @host = @crew.members.first
    @trip = @crew.trips.create!(resort: @vail, starts_on: Date.current + 3, ends_on: Date.current + 5, created_by: @host)
    @trip.rsvps.create!(crew_member: @host, status: "in")
  end

  test "the trip page shows the snow for the dates, who's in, and lodging sized to the crew" do
    get trip_page_path(@trip.token)
    assert_response :success
    assert_select "h1", /1 in: You/
    assert_select "section[aria-label='Snow and countdown']", /forecast for your dates|No new snow in the forecast yet/
    assert_select "#stay a[href*='vrbo.com'][href*='startDate=#{@trip.starts_on.iso8601}'][href*='adults=2']"
    assert_select "#stay a[href*='booking.com'][href*='group_adults=2']"
    assert_select "a[href=?]", trip_calendar_path(@trip.token)
  end

  test "a friend from the link joins the crew and the trip in one tap" do
    cookies.delete("crew_#{@crew.token}")
    get trip_page_path(@trip.token, from: @host.id)
    assert_select "h2", "Justin invited you"
    assert_difference -> { @crew.members.count } => 1, -> { @trip.rsvps.count } => 1 do
      post trip_rsvp_path(@trip.token), params: { status: "in", member_name: "Jay", pass: "ikon", from: @host.id }
    end
    jay = @crew.members.find_by(name: "Jay")
    assert_equal @host, jay.invited_by
    follow_redirect!
    assert_select "h1", /2 in: You and Justin/
    assert_select "[role=status]", /You're in/
    assert_select "#stay a[href*='vrbo.com'][href*='adults=2']"
  end

  test "an existing member on a new phone taps their name instead of joining twice" do
    @crew.members.create!(member_token: "sam-token", name: "Sam", pass: "ikon")
    cookies.delete("crew_#{@crew.token}")
    assert_no_difference -> { @crew.members.count } do
      post trip_rsvp_path(@trip.token, status: "in"), params: { member_id: @crew.members.find_by(name: "Sam").id }
    end
    assert_equal "in", @trip.reload.status_for(@crew.members.find_by(name: "Sam"))
  end

  test "far-out trips never show a made-up inch total" do
    far = @crew.trips.create!(resort: @vail, starts_on: Date.current + 40, ends_on: Date.current + 42)
    get trip_page_path(far.token)
    assert_response :success
    assert_no_match(/forecast for your dates/, response.body)
    assert_match(/live forecast .*starts/i, response.body)
  end

  test "add to calendar downloads an all-day event for the trip dates" do
    get trip_calendar_path(@trip.token)
    assert_equal "text/calendar", response.media_type
    assert_includes response.body, "DTSTART;VALUE=DATE:#{@trip.starts_on.strftime('%Y%m%d')}"
    assert_includes response.body, "DTEND;VALUE=DATE:#{(@trip.ends_on + 1).strftime('%Y%m%d')}"
  end

  test "trip dates must make sense" do
    bad = @crew.trips.build(resort: @vail, starts_on: Date.current + 5, ends_on: Date.current + 3)
    assert_not bad.valid?
    long = @crew.trips.build(resort: @vail, starts_on: Date.current, ends_on: Date.current + 20)
    assert_not long.valid?
  end

  test "setting your airport turns the flight link into your own round trip" do
    post trip_airport_path(@trip.token), params: { home_airport: "aus" }
    assert_equal "AUS", @host.reload.home_airport
    get trip_page_path(@trip.token)
    to = @vail.nearest_airport_code
    assert_select "#stay a[href*='kayak.com/flights/AUS-#{to}/#{@trip.starts_on.iso8601}/#{@trip.ends_on.iso8601}']", text: /Your flight: AUS to #{to}/
    post trip_airport_path(@trip.token), params: { home_airport: "not an airport" }
    assert_nil @host.reload.home_airport
  end

  test "only the person who made a trip can cancel it, and the crew stays" do
    post plan_trip_path, params: { resort: resorts(:vail).slug, starts_on: Date.current + 10, ends_on: Date.current + 12, member_name: "Justin" }
    trip = Trip.last
    friend = open_session
    friend.post trip_rsvp_path(trip.token), params: { status: "in", member_name: "Jay" }
    friend.get trip_page_path(trip.token)
    assert_no_match(/Cancel this trip/, friend.response.body)
    friend.delete trip_cancel_path(trip.token)
    assert Trip.exists?(trip.id), "a friend can't cancel"
    get trip_page_path(trip.token)
    assert_select "summary", "Cancel this trip"
    delete trip_cancel_path(trip.token)
    assert_redirected_to crew_page_path(trip.crew.token)
    refute Trip.exists?(trip.id)
    assert Crew.exists?(trip.crew_id)
  end

  test "the trip link preview is the trip card, and the card renders" do
    get trip_page_path(@trip.token)
    assert_select "meta[property='og:image'][content*='/og/trips/#{@trip.token}.png']"
    assert_select "meta[name=description][content^='Justin wants to ski Vail']"
    get trip_og_image_path(@trip.token)
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "a creator with no name is asked for one, and it goes on the invite" do
    @host.update!(name: nil)
    get trip_page_path(@trip.token)
    assert_select "form[action=?] input[name=member_name]", trip_name_path(@trip.token)
    post trip_name_path(@trip.token), params: { member_name: "Alex" }
    assert_equal "Alex", @host.reload.name
    get trip_page_path(@trip.token)
    assert_select "form[action=?]", trip_name_path(@trip.token), count: 0
    assert_select "[data-share-text-value^='Alex wants to ski Vail']"
  end

  test "a new trip from a phone that already gave a name in another crew uses that name" do
    post plan_trip_path, params: { resort: @vail.slug, starts_on: (Date.current + 9).iso8601, ends_on: (Date.current + 10).iso8601 }
    trip = Trip.order(:created_at).last
    assert_not_equal @crew, trip.crew
    assert_equal "Justin", trip.created_by.name
    assert trip.invite_text.start_with?("Justin wants to ski Vail")
  end
end

