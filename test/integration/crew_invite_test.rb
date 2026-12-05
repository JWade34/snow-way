require "test_helper"
require "minitest/mock"

# A friend opening a crew invite: counted, joined right away, then asked for a name. Nothing gets lost on the way
# to the App Store.
class CrewInviteTest < ActionDispatch::IntegrationTest
  IPHONE = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"

  setup do
    post "/crew", params: { name: "Out of Town Thrashers", member_name: "Justin", pass: "ikon" }
    @crew = Crew.last
    @justin = @crew.members.first
    cookies.delete("crew_#{@crew.token}") # now we're the friend's phone
  end

  test "opening an invite counts it and joins on load, without the app banner that loses the crew" do
    get crew_page_path(@crew.token, from: @justin.id), headers: { "User-Agent" => IPHONE }
    assert_equal 1, @crew.reload.invite_opens
    assert_select "form[data-controller=crew-autojoin] input[name=auto][value='1']"
    assert_select "meta[name=apple-itunes-app]", count: 0
    assert_equal 1, @crew.members.count, "just opening the page doesn't join (link previews fetch it too)"
  end

  test "link previews and the creator's own visits aren't counted or auto-joined" do
    get crew_page_path(@crew.token, from: @justin.id), headers: { "User-Agent" => "facebookexternalhit/1.1 Facebot Twitterbot/1.0" }
    assert_equal 0, @crew.reload.invite_opens
    assert_select "form[data-controller=crew-autojoin]", count: 0
    get crew_page_path(@crew.token), headers: { "User-Agent" => IPHONE }
    assert_select "form[data-controller=crew-autojoin]", { count: 0 }, "a plain link (no inviter) shows the normal join form"
  end

  test "the auto-join adds a nameless friend, who can then add a name and pass" do
    post crew_join_path(@crew.token), params: { auto: 1, from: @justin.id }, headers: { "User-Agent" => IPHONE }
    friend = @crew.members.order(:created_at).last
    assert friend.guest?
    assert_equal @justin, friend.invited_by
    AppLinks.stub(:app_store_url, "https://apps.apple.com/app/id6840412790") do
      follow_redirect!(headers: { "User-Agent" => IPHONE })
    end
    assert_select "h2", "You're in. Who are you?"
    assert_select "a[href='#{crew_get_app_path(@crew.token)}']"
    assert_select "[data-crew-paste-url-value*='/claim?key=']"

    post crew_join_path(@crew.token), params: { member_name: "Sam", pass: "epic" }
    assert_equal [ "Sam", "epic" ], [ friend.reload.name, friend.pass ]
    assert_equal 2, @crew.members.count
  end

  test "a friend already in on another phone taps their name and the empty spot goes away" do
    post crew_join_path(@crew.token), params: { auto: 1, from: @justin.id }
    assert_equal 2, @crew.members.count
    post crew_join_path(@crew.token), params: { member_id: @justin.id }
    assert_equal 1, @crew.members.count
    follow_redirect!
    assert_select "li", text: /Justin.*\(you\)/
  end

  test "Get it is counted and goes to the App Store" do
    post crew_join_path(@crew.token), params: { auto: 1, from: @justin.id }
    get crew_get_app_path(@crew.token), headers: { "User-Agent" => IPHONE }
    assert_equal 1, @crew.reload.app_taps
    assert_response :redirect
  end

  test "a pasted claim link opens the crew as that member" do
    key = Rails.application.message_verifier(:crew_claim).generate(@justin.id, purpose: @crew.token, expires_in: 2.days)
    get find_crew_path(link: "https://snowway.app/crew/#{@crew.token}/claim?key=#{CGI.escape(key)}")
    assert_redirected_to crew_claim_path(@crew.token, key: key)
    follow_redirect!
    follow_redirect!
    assert_select "li", text: /Justin.*\(you\)/
  end
end
