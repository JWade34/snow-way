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
end
