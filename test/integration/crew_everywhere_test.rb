require "test_helper"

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

  test "the iPhone app claims crew and resort links" do
    get "/.well-known/apple-app-site-association"
    details = JSON.parse(response.body).dig("applinks", "details").first
    assert_equal [ "K36P898K34.app.snowway" ], details["appIDs"]
    assert_includes details["components"], { "/" => "/crew/*" }
  end
end
