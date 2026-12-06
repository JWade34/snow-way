require "test_helper"

# Sharing a storm with friends, crew invite credit, and the crew's "Who's in?" answers.
class SharingTest < ActionDispatch::IntegrationTest
  setup do
    resorts(:vail).update!(pass: "epic", other_passes: [])
    resorts(:breckenridge).update!(pass: "epic", other_passes: [])
  end

  test "resort pages offer a ready-made share message with a tagged link and a crew starter" do
    get "/resorts/vail"
    assert_select "[data-controller=share][data-share-placement-value=resort]" do |el|
      assert_match(/\AVail is getting \d+" of snow in the next 7 days\. Who's in\?\z/, el.first["data-share-text-value"])
      assert_equal "https://snowway.app/resorts/vail?utm_source=share&utm_medium=friend&utm_campaign=resort", el.first["data-share-url-value"]
    end
    assert_select "[data-controller=share] button", text: /Share this storm/
    assert_select "[data-controller=share] a[href='/crew/new?resort=vail']", text: "Start a Vail crew"
  end

  test "the live powder report has a share button; archived ones don't" do
    get "/powder-report"
    assert_select "[data-controller=share][data-share-placement-value=powder_report]" do |el|
      assert_match(/\AWhere the powder is this week: .+Who's in\?\z/, el.first["data-share-text-value"])
    end
  end

  test "invite links credit the inviter, and the new member sees who invited them" do
    post "/crew", params: { name: "Shredders", member_name: "Jo", pass: "epic" }
    crew = Crew.last
    jo = crew.members.first
    get "/crew/#{crew.token}"
    assert_select "[data-controller=crew-invite][data-crew-invite-url-value='https://snowway.app/crew/#{crew.token}?from=#{jo.id}']"
    assert_select "[data-crew-invite-text-value*='leads with']" # names the crew's snowiest resort

    friend = open_session
    friend.get "/crew/#{crew.token}?from=#{jo.id}"
    friend.assert_select "header p", text: "Jo invited you to the"
    friend.post "/crew/#{crew.token}/join", params: { member_name: "Sam", pass: "epic", from: jo.id }
    assert_equal jo, crew.members.find_by(name: "Sam").invited_by

    get "/crew/#{crew.token}"
    assert_select "p", text: "1 friend has joined from your link."
    assert_select "li", text: /Jo.*\+1/

    stranger = open_session # a made-up or other-crew id gives no credit
    stranger.post "/crew/#{crew.token}/join", params: { member_name: "Lee", pass: "epic", from: 999_999 }
    assert_nil crew.members.find_by(name: "Lee").invited_by
  end

  test "members answer Who's in for the crew's top resort; others only see the answers" do
    post "/crew", params: { name: "Pow", member_name: "Jo", pass: "epic" }
    crew = Crew.last
    get "/crew/#{crew.token}"
    assert_select "#whos-in h2", text: /Who's in for/
    lead = crew.ranking.first.first
    post "/crew/#{crew.token}/rsvp", params: { resort_id: lead.id, rsvp: "in" }
    assert_redirected_to "/crew/#{crew.token}#whos-in"
    follow_redirect!
    assert_select "#whos-in button[aria-pressed=true][value=in]"
    assert_select "#whos-in summary", text: /In: Jo/ # answered: one line, Change opens the buttons

    viewer = open_session
    viewer.get "/crew/#{crew.token}"
    viewer.assert_select "#whos-in form", count: 0
    viewer.post "/crew/#{crew.token}/rsvp", params: { resort_id: lead.id, rsvp: "maybe" }
    assert_equal "in", crew.members.first.reload.rsvp # non-members can't answer

    crew.members.first.update!(rsvp_at: 8.days.ago)
    get "/crew/#{crew.token}"
    assert_select "#whos-in li", count: 0 # answers expire after a week
  end
end
