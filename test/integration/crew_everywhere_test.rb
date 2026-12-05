require "test_helper"
require "minitest/mock"

# One crew across Safari, the app and a new phone (each keeps its own cookies).
class CrewEverywhereTest < ActionDispatch::IntegrationTest
  setup do
    post "/crew", params: { name: "Vail 2005", member_name: "Justin", pass: "epic" }
    @crew = Crew.last
    @justin = @crew.members.first
    cookies.delete("crew_#{@crew.token}") # now we're the app, which has never seen this crew
  end

  test "a pasted crew link opens the crew with 'Which one is you?', and tapping your name links this device" do
    get find_crew_path(link: "Join us! https://snowway.app/crew/#{@crew.token}?from=#{@justin.id}")
    assert_redirected_to crew_page_path(@crew.token, find: 1)
    follow_redirect!
    assert_select "h2", "Which one is you?"
    post crew_join_path(@crew.token), params: { member_id: @justin.id }
    follow_redirect!
    assert_select "li", text: /Justin.*\(you\)/
    assert_equal 1, @crew.members.count
  end

  test "a link that isn't a crew says so on the Crew tab" do
    get find_crew_path(link: "hello")
    follow_redirect!
    follow_redirect! if response.redirect?
    assert_select "p[role=status]", text: /doesn't look like a crew link/
  end

  test "the app hand-off key logs this device in as that member; a bad key does nothing" do
    get crew_claim_path(@crew.token, key: "nope")
    follow_redirect!
    assert_select "li", text: /\(you\)/, count: 0
    key = Rails.application.message_verifier(:crew_claim).generate(@justin.id, purpose: @crew.token, expires_in: 1.hour)
    get crew_claim_path(@crew.token, key: key)
    follow_redirect!
    assert_select "li", text: /Justin.*\(you\)/
  end

  test "the iPhone app claims every page link, but not files, feeds, admin or email links" do
    get "/.well-known/apple-app-site-association"
    details = JSON.parse(response.body).dig("applinks", "details").first
    assert_equal [ "K36P898K34.app.snowway" ], details["appIDs"]
    assert_equal({ "/" => "/*" }, details["components"].last) # crews, resorts, event and custom page links
    excluded = details["components"].select { |c| c["exclude"] }.map { |c| c["/"] }
    %w[/admin* /unsubscribe/* /share/* *.png].each { |path| assert_includes excluded, path }
  end

  test "a member in iPhone Safari is offered the app (copying a link to their own spot), and the app's Crew tab can paste it" do
    post crew_join_path(@crew.token), params: { member_id: @justin.id }
    AppLinks.stub(:app_store_url, "https://apps.apple.com/app/id6840412790") do
      get crew_page_path(@crew.token), headers: { "User-Agent" => "Mozilla/5.0 (iPhone; CPU iPhone OS 18_7) Safari" }
      assert_select "[data-controller=crew-paste][data-crew-paste-url-value^=?] a[data-action='crew-paste#copy']", "https://snowway.app/crew/#{@crew.token}/claim?key="
    end
    get new_crew_path, headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    assert_select "button[data-action='crew-paste#paste']", text: /Paste crew link/
  end

  test "the app's middle tab is Crew" do
    get root_path, headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    assert_equal %w[powder near-me crew plan alerts], css_select("nav.app-tabs a[data-tab]").map { |a| a["data-tab"] }
  end

  test "desktop invites copy the link, and the phone link opens the crew as you on another device" do
    post "/crew", params: { name: "Desk Crew", member_name: "Justin", pass: "ikon" }
    crew = Crew.find_by(name: "Desk Crew")
    get crew_page_path(crew.token), headers: { "User-Agent" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)" }
    assert_select "button span", "Copy link for the group chat"
    assert_select "a[href^='sms:']", false
    link = css_select("[data-crew-invite-url-value*='/claim?key=']").first["data-crew-invite-url-value"]
    phone = open_session
    phone.get link.sub("https://snowway.app", "")
    phone.follow_redirect!
    assert_match(/\(you\)/, phone.response.body)
    phone.get crew_page_path(crew.token), headers: { "User-Agent" => "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X)" }
    phone.assert_select "a[href^='sms:'][data-action='crew-invite#shareOrText']", /Share to group chat/
    phone.assert_select "a[href^='sms:']", "Text it"
  end
end
