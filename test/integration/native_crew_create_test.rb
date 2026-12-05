require "test_helper"

# "Start a crew" from the iPhone app's native screen: the same crew as the website makes, plus a one-time claim link
# the app opens in its web view so the crew is remembered on the phone.
class NativeCrewCreateTest < ActionDispatch::IntegrationTest
  APP = { "User-Agent" => "SnowWay/2 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1", "X-SnowWay-Native" => "1", "Accept" => "application/json" }

  test "the app makes a crew and gets back the share text and a claim link" do
    ActionController::Base.allow_forgery_protection = true
    post "/crew", params: { name: "Dawn Patrol", member_name: "Justin", pass: "ikon", resort_slug: resorts(:vail).slug }, headers: APP
    assert_response :success
    body = response.parsed_body
    crew = Crew.find_by(token: body["token"])
    assert_equal "Dawn Patrol", crew.name
    assert_equal resorts(:vail), crew.home_resort
    assert_equal [ "Justin", "ikon", "iPhone app" ], crew.members.first.then { |m| [ m.name, m.pass, m.platform ] }
    assert_includes body["invite_text"], "Dawn Patrol"
    assert_match %r{\A/crew/#{crew.token}/claim\?key=}, body["claim_path"]

    get body["claim_path"]
    follow_redirect!
    assert_select "li", text: /Justin.*\(you\)/
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "the app's crew screen gets the crew page as data, knows who you are, and can answer Who's in" do
    post "/crew", params: { name: "Dawn Patrol", member_name: "Justin", pass: "ikon", resort_slug: resorts(:vail).slug }, headers: APP
    token = response.parsed_body["token"]
    get response.parsed_body["claim_path"] # the web view remembers the crew (sets the crew cookie)

    get "/crew/#{token}", headers: { "Accept" => "application/json" }
    body = response.parsed_body
    assert_equal "Dawn Patrol", body["name"]
    assert_equal [ true ], body["members"].map { |m| m["me"] }
    assert body["creator"]
    assert_includes body["invite_text"], "Dawn Patrol"
    assert_equal [ "in", "maybe", "out" ], body["rsvp_options"].map { |o| o["key"] }

    if body["lead"]
      post "/crew/#{token}/rsvp", params: { resort_id: body["lead"]["id"], rsvp: "in" }, headers: APP
      assert_equal true, response.parsed_body["ok"]
      get "/crew/#{token}", headers: { "Accept" => "application/json" }
      assert_equal "in", response.parsed_body["my_rsvp"]
    end
  end

  test "a double tap on Create crew gets back the same crew, not a copy" do
    post "/crew", params: { name: "Dawn Patrol", member_name: "Justin", pass: "ikon" }, headers: APP
    first = response.parsed_body["token"]
    get response.parsed_body["claim_path"] # the phone now has the crew cookie
    assert_no_difference("Crew.count") do
      post "/crew", params: { name: "Dawn Patrol", member_name: "Justin", pass: "ikon" }, headers: APP
    end
    assert_equal first, response.parsed_body["token"]
  end

  test "crew settings answer the app in JSON" do
    post "/crew", params: { name: "Dawn Patrol", member_name: "Justin", pass: "ikon" }, headers: APP
    token = response.parsed_body["token"]
    get response.parsed_body["claim_path"]
    post "/crew/#{token}/rename", params: { name: "Kick it" }, headers: APP
    assert_equal "Kick it", response.parsed_body["name"]
    post "/crew/#{token}/home", params: { resort_slug: resorts(:vail).slug }, headers: APP
    assert_equal resorts(:vail).name, response.parsed_body["home"]
    post "/crew/#{token}/email", params: { email: "nope" }, headers: APP
    assert_response :unprocessable_entity
    post "/crew/#{token}/leave", headers: APP
    assert response.parsed_body["ok"]
  end
end
