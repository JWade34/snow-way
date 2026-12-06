require "test_helper"

# Ski days shared with a crew: totals only, "rode with" for the same resort, day and time, and the season leaderboard.
class CrewSkiDaysTest < ActionDispatch::IntegrationTest
  APP = { "X-SnowWay-Native" => "1", "Accept" => "application/json" }

  def start_crew
    post "/crew", params: { name: "Dawn Patrol", member_name: "Justin", pass: "ikon" }, headers: APP
    token = response.parsed_body["token"]
    get response.parsed_body["claim_path"]
    token
  end

  def day(id, start: "2026-12-12T16:00:00Z", finish: "2026-12-12T22:00:00Z", resort: "vail", vertical: 5000)
    { day_id: id, started_at: start, ended_at: finish, skied_on: "2026-12-12", resort_slug: resort, sport: "ski",
      vertical_m: vertical, runs: 9, top_speed_ms: 18.2 }
  end

  test "a friend who skied the same resort at the same time shows as rode with, both ways" do
    token = start_crew
    post "/crew/#{token}/days", params: day("a1"), headers: APP
    assert_response :success
    assert_equal [], response.parsed_body["rode_with"]

    friend = open_session
    friend.post "/crew/#{token}/join"
    friend.post "/crew/#{token}/days", params: day("b1", start: "2026-12-12T18:00:00Z"), headers: APP
    assert_equal [ "Justin" ], friend.response.parsed_body["rode_with"]

    post "/crew/#{token}/days", params: day("a1"), headers: APP # sent again later: same day, now with the friend
    assert_equal [ "A friend" ], response.parsed_body["rode_with"]
    assert_equal 1, CrewSkiDay.where(day_id: "a1").count, "re-sending updates, never duplicates"
  end

  test "a different resort or a different time of day is not rode with" do
    token = start_crew
    friend = open_session
    friend.post "/crew/#{token}/join"
    friend.post "/crew/#{token}/days", params: day("b1", resort: "breckenridge"), headers: APP
    friend.post "/crew/#{token}/days", params: day("b2", start: "2026-12-12T23:00:00Z", finish: "2026-12-13T01:00:00Z"), headers: APP
    post "/crew/#{token}/days", params: day("a1"), headers: APP
    assert_equal [], response.parsed_body["rode_with"]
  end

  test "only members can share, and nonsense is refused" do
    token = start_crew
    stranger = open_session
    stranger.post "/crew/#{token}/days", params: day("x"), headers: APP
    assert_equal 403, stranger.response.status
    post "/crew/#{token}/days", params: day("bad", vertical: -5), headers: APP
    assert_response :unprocessable_entity
    post "/crew/#{token}/days", params: day("bad2", start: "2026-12-12T22:00:00Z", finish: "2026-12-12T16:00:00Z"), headers: APP
    assert_response :unprocessable_entity
  end

  test "the crew page has the season leaderboard, most vertical first" do
    travel_to Time.zone.parse("2026-12-20 12:00") do
      token = start_crew
      post "/crew/#{token}/days", params: day("a1", vertical: 3000), headers: APP
      post "/crew/#{token}/days", params: day("a2", start: "2026-12-13T16:00:00Z", finish: "2026-12-13T20:00:00Z", vertical: 2000).merge(skied_on: "2026-12-13"), headers: APP
      friend = open_session
      friend.post "/crew/#{token}/join"
      friend.post "/crew/#{token}/days", params: day("b1", vertical: 6000), headers: APP
      get "/crew/#{token}", headers: { "Accept" => "application/json" }
      season = response.parsed_body["season"]
      assert_equal [ [ "A friend", 1, 6000, false ], [ "Justin", 2, 5000, true ] ], season.map { |r| r.values_at("name", "days", "vertical_m", "me") }
    end
  end

  test "seasons start August 1" do
    assert_equal Date.new(2026, 8, 1), CrewSkiDay.season_start(Date.new(2027, 3, 1))
    assert_equal Date.new(2026, 8, 1), CrewSkiDay.season_start(Date.new(2026, 8, 1))
    assert_equal Date.new(2025, 8, 1), CrewSkiDay.season_start(Date.new(2026, 7, 31))
  end
end
