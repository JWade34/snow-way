require "test_helper"

# Crews are mostly one trip (J 12/7): a group flies in together, shares a rental and buys the same pass.
# "Start a crew" can make the trip, the crew screen leads with it, and the trip shows how it went.
class CrewTripsTest < ActionDispatch::IntegrationTest
  APP = { "User-Agent" => "SnowWay/2 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1", "X-SnowWay-Native" => "1", "Accept" => "application/json" }

  def start_crew(**extra)
    post "/crew", params: { name: "Dallas Crew", member_name: "Justin", pass: "none", resort_slug: resorts(:vail).slug }.merge(extra), headers: APP
    body = response.parsed_body
    get body["claim_path"] # this phone is now Justin in the crew
    [ Crew.find_by!(token: body["token"]), body ]
  end

  test "a resort and dates make the crew's trip, with you in; the invite names it" do
    from, to = Date.current + 20, Date.current + 23
    crew, body = start_crew(starts_on: from.iso8601, ends_on: to.iso8601)
    assert_nil crew.home_resort, "a trip crew has a trip, not a home mountain"
    trip = crew.trips.sole
    assert_equal [ resorts(:vail), from, to ], [ trip.resort, trip.starts_on, trip.ends_on ]
    assert_equal [ "in" ], trip.rsvps.map(&:status)
    assert_includes body["invite_text"], "Vail, #{trip.dates_label}"

    get "/crew/#{crew.token}", headers: { "Accept" => "application/json" }
    nt = response.parsed_body["next_trip"]
    assert_equal [ trip.token, "vail", "20 days to go" ], [ nt["token"], nt["resort"]["slug"], nt["countdown"] ]
    assert_equal [ "in" ], [ nt["my_status"] ]
    assert_equal 1, nt["going"].size
    assert_match "checkin=#{from.iso8601}", nt["stay_path"]
  end

  test "a resort alone is still the crew's home mountain, and dates that don't make sense make no trip" do
    crew, = start_crew
    assert_equal resorts(:vail), crew.home_resort
    assert_empty crew.trips
    crew2, = start_crew(name: "Other", starts_on: (Date.current - 5).iso8601, ends_on: (Date.current - 2).iso8601)
    assert_empty crew2.trips
    assert_equal resorts(:vail), crew2.home_resort, "bad dates fall back to the home mountain"
  end

  test "a trip that just ended stays up for three days, then the crew has no next trip" do
    crew, = start_crew(starts_on: (Date.current + 1).iso8601, ends_on: (Date.current + 3).iso8601)
    trip = crew.trips.sole
    assert_equal trip, crew.next_trip(Date.current + 5)
    assert_nil crew.next_trip(Date.current + 7)
  end

  test "the trip recap: each person's days, vertical, runs and top speed in the trip dates" do
    crew, = start_crew(starts_on: Date.current.iso8601, ends_on: (Date.current + 2).iso8601)
    me = crew.members.sole
    friend = crew.members.create!(member_token: SecureRandom.hex(16), name: "Sam", pass: "epic")
    day = ->(m, id, on, vert, runs, top) { CrewSkiDay.create!(crew_member: m, day_id: id, resort: resorts(:vail), skied_on: on, started_at: on.to_time + 9.hours, ended_at: on.to_time + 15.hours, vertical_m: vert, runs: runs, top_speed_ms: top) }
    day.(me, "a", Date.current, 3000, 20, 20)
    day.(friend, "b", Date.current, 4000, 25, 25)
    day.(friend, "c", Date.current - 10, 9999, 50, 30) # before the trip: not counted

    get "/trip/#{crew.trips.sole.token}", headers: { "Accept" => "application/json" }
    recap = response.parsed_body["recap"]
    assert_equal "The trip so far", recap["title"]
    assert_equal [ "Sam", "Justin" ], recap["rows"].map { |r| r["name"] }
    assert_equal [ 13123, 25, 56 ], recap["rows"].first.values_at("vertical_ft", "runs", "top_mph")
    assert_equal [ false, true ], recap["rows"].map { |r| r["me"] }
    assert_equal 22966, recap["total_vertical_ft"]
    assert_includes recap["share_text"], "2 of us skied 22,966 vertical feet. Sam led with 13,123."
    # The trip's planning facts, like the Plan tab: the airport, and the pages that book and pack the trip.
    body = response.parsed_body
    assert body["airport_name"].present?
    assert_match(/\AUp to \$\d+ at the window/, body["lift_ticket_line"])
    assert_match %r{\A/resorts/vail/stay\?}, body["stay_path"], "stay_path stays the lodging search"
    assert_match %r{\A/guides/}, body["gear_path"]
  end

  test "a friend opening the invite on the web sees the trip it names, not this week's pick" do
    crew, = start_crew(starts_on: (Date.current + 9).iso8601, ends_on: (Date.current + 11).iso8601)
    reset! # a new phone, not in the crew
    get "/crew/#{crew.token}"
    assert_response :success
    assert_select "a[href='/trip/#{crew.trips.sole.token}']", text: /Our trip.*Vail.*In: Justin/m
    assert_select "#whos-in", false, "the weekly Who's in waits; the trip has its own"
  end

  test "no recap before the trip starts" do
    crew, = start_crew(starts_on: (Date.current + 4).iso8601, ends_on: (Date.current + 6).iso8601)
    get "/trip/#{crew.trips.sole.token}", headers: { "Accept" => "application/json" }
    assert_nil response.parsed_body["recap"]
  end
end
