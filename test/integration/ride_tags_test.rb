require "test_helper"

# "Rode with" tags for friends not on SnowWay yet: the link, its page, the friend's app accepting it, and later days
# tagging the two of them together.
class RideTagsTest < ActionDispatch::IntegrationTest
  APP = { "X-SnowWay-Native" => "1", "Accept" => "application/json" }
  IPHONE = { "User-Agent" => "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Version/18.0 Mobile/15E148 Safari/604.1" }

  def day(id, start: "2026-12-12T16:00:00Z", finish: "2026-12-12T22:00:00Z", resort: "vail", vertical: 4300)
    { day_id: id, started_at: start, ended_at: finish, skied_on: "2026-12-12", resort_slug: resort, sport: "ski",
      vertical_m: vertical, runs: 11, top_speed_ms: 19.4 }
  end

  def tag(name, day_params = day("a1"), session = self)
    session.post "/r", params: day_params.merge(name: name, my_name: "Justin"), headers: APP
    session.response.parsed_body
  end

  test "tagging a friend makes a two-person crew, a link and a text with the day" do
    body = tag("Sam")
    assert_response :success
    assert_match %r{\Ahttps://snowway\.app/r/[a-z0-9]{8}\z}, body["url"]
    assert_equal "Justin & Sam", body["crew_name"]
    assert_includes body["text"], "Vail with you on Saturday"
    assert_includes body["text"], "14,108 ft"
    assert_includes body["text"], body["url"]
    assert body["claim_path"].present?, "a new crew comes with a claim link so the app's web view remembers it"
    t = RideTag.find_by!(token: body["token"])
    assert_equal "Justin", t.inviter.name
    assert_equal 4300, t.crew_ski_day.vertical_m
  end

  test "tagging the same friend again reuses their crew, and the same day doesn't make a second tag" do
    first = tag("Sam")
    again = tag("sam")
    assert_equal first["token"], again["token"]
    later = tag("Sam", day("a2", start: "2026-12-13T16:00:00Z", finish: "2026-12-13T20:00:00Z").merge(skied_on: "2026-12-13"))
    assert_not_equal first["token"], later["token"]
    assert_equal first["crew_token"], later["crew_token"]
    assert_nil later["claim_path"]
    other = tag("Alex")
    assert_not_equal first["crew_token"], other["crew_token"], "each friend gets their own small crew"
    assert_equal 2, Crew.count
  end

  test "the link's page shows the day and a Get SnowWay button that copies the link" do
    body = tag("Sam")
    friend = open_session
    friend.get "/r/#{body["token"]}", headers: IPHONE
    assert_equal 200, friend.response.status
    page = friend.response.body
    assert_includes page, "Justin rode with Sam"
    assert_includes page, "14,108"
    assert_includes page, "noindex"
    assert_equal 1, RideTag.find_by!(token: body["token"]).opens
    assert_includes page, "/crew/#{body["crew_token"]}", "no App Store link yet: join the crew on the web"
    assert_includes page, "ride-tag_signup_email", "friends who can't get the app can still get the emails"
    friend.get "/r/#{body["token"]}", headers: { "User-Agent" => "facebookexternalhit/1.1" }
    assert_equal 1, RideTag.find_by!(token: body["token"]).opens, "link previews aren't counted"
  end

  test "on an iPhone the page's Get SnowWay copies the link on the way to the App Store" do
    body = tag("Sam")
    previous, ENV["APP_STORE_ID"] = ENV["APP_STORE_ID"], "6840412790"
    friend = open_session
    friend.get "/r/#{body["token"]}", headers: IPHONE
    assert_includes friend.response.body, %(data-crew-paste-url-value="#{body["url"]}")
    assert_includes friend.response.body, "/r/#{body["token"]}/app"
    assert_not_includes friend.response.body, "ride-tag_signup_email", "on an iPhone the one ask is the app"
    friend.get "/r/#{body["token"]}/app", headers: IPHONE
    assert_match %r{apps\.apple\.com/app/apple-store/id6840412790\?.*ct=web-ride-tag}, friend.response.location
  ensure
    ENV["APP_STORE_ID"] = previous
  end

  test "the friend's app accepts: joins as the friend, gets the day, and later days tag them together" do
    body = tag("Sam")
    friend = open_session
    friend.post "/r/#{body["token"]}/accept", params: { member_name: "Sammy" }, headers: APP
    assert_equal 200, friend.response.status
    reply = friend.response.parsed_body
    assert_equal "Justin", reply["inviter"]
    assert_equal "vail", reply["day"]["resort_slug"]
    assert_equal 4300, reply["day"]["vertical_m"]
    assert reply["claim_path"].present?
    t = RideTag.find_by!(token: body["token"])
    assert_equal "Sammy", t.claimed_by.name
    assert_equal 2, t.crew.members.count

    # The day counts for the friend in this crew: they rode together, both ways.
    copy = t.claimed_by.ski_days.find_by!(day_id: "tag-#{t.token}")
    assert_equal [ "Justin" ], copy.rode_with.map(&:display_name)
    assert_equal [ "Sammy" ], t.crew_ski_day.rode_with.map(&:display_name)

    # Accepting twice (a second tap) doesn't add the friend twice.
    friend.post "/r/#{body["token"]}/accept", headers: APP
    assert_equal 2, t.crew.reload.members.count

    # The tagger's app sees it joined.
    get "/r/status", params: { tokens: body["token"] }, headers: APP
    assert_equal [ { "token" => body["token"], "name" => "Sam", "joined" => true, "joined_name" => "Sammy" } ], response.parsed_body["tags"]
  end

  test "a forwarded link never hands over the friend's spot or the inviter's" do
    body = tag("Sam")
    sam = open_session
    sam.post "/r/#{body["token"]}/accept", headers: APP
    t = RideTag.find_by!(token: body["token"])
    sam_member = t.claimed_by
    stranger = open_session
    stranger.post "/r/#{body["token"]}/accept", params: { member_name: "Sam", member_id: t.inviter_id }, headers: APP
    assert_equal 200, stranger.response.status
    newcomer = t.crew.members.order(:id).last
    assert_not_includes [ sam_member.id, t.inviter_id ], newcomer.id, "a new member, never Sam's or Justin's"
    assert_equal sam_member, t.reload.claimed_by, "the first friend keeps the tag"
    assert_equal 1, CrewSkiDay.where(day_id: "tag-#{t.token}").count, "the day is copied once, for the friend who claimed it"
  end

  test "a group crew with someone of the same name isn't reused for a new friend" do
    post "/crew", params: { name: "Big Group", member_name: "Justin" }, headers: APP
    group = response.parsed_body["token"]
    other = open_session
    other.post "/crew/#{group}/join", params: { member_name: "Sam" }
    body = tag("Sam")
    assert_not_equal group, body["crew_token"]
  end

  test "you can't accept your own tag, strangers can't see your tags' status, and the app endpoints are app-only" do
    body = tag("Sam")
    post "/r/#{body["token"]}/accept", headers: APP
    assert_response :unprocessable_entity
    assert_not RideTag.find_by!(token: body["token"]).claimed?

    stranger = open_session
    stranger.get "/r/status", params: { tokens: body["token"] }, headers: APP
    assert_equal [], stranger.response.parsed_body["tags"]
    stranger.post "/r", params: { name: "Sam" }
    assert_equal 404, stranger.response.status

    post "/r", params: { name: "  " }, headers: APP
    assert_response :unprocessable_entity
  end

  test "a tag without a day still works" do
    post "/r", params: { name: "Sam", my_name: "Justin" }, headers: APP
    assert_response :success
    get "/r/#{response.parsed_body["token"]}"
    assert_response :success
    assert_includes response.body, "Justin rode with Sam"
  end

  test "leaving the crew removes its tags" do
    body = tag("Sam")
    post "/crew/#{body["crew_token"]}/leave", headers: APP
    assert_nil RideTag.find_by(token: body["token"])
  end
end
