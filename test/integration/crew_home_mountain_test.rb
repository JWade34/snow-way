require "test_helper"

class CrewHomeMountainTest < ActionDispatch::IntegrationTest
  setup { @vail = resorts(:vail) }

  test "a resort page starts that mountain's crew, prefilled" do
    get resort_path(@vail)
    assert_select "a[href=?]", new_crew_path(resort: @vail.slug), text: "Start a #{@vail.name} crew"
    get new_crew_path(resort: @vail.slug)
    assert_select "h1", "Start a #{@vail.name} crew"
    assert_select "input[name=resort_slug][value=?]", @vail.slug
    assert_select "input#crew_name[value=?]", @vail.name
  end

  test "creating with a home mountain leads the crew page with it" do
    post "/crew", params: { name: "", member_name: "Jo", pass: "epic", resort_slug: @vail.slug }
    crew = Crew.last
    assert_equal @vail, crew.home_resort
    assert_equal @vail.name, crew.name # blank name falls back to the mountain
    follow_redirect!
    assert_select "p", text: "Our mountain"
    assert_match "Jo invited you to the #{crew.name} crew on SnowWay", crew.invite_text("https://snowway.app/crew/x", crew.lead, from: crew.members.first)
  end

  test "only the crew's creator can change or remove the home mountain" do
    post "/crew", params: { name: "Shredders", member_name: "Jo", pass: "epic", resort_name: @vail.name }
    crew = Crew.last
    assert_equal @vail, crew.home_resort
    post crew_home_path(crew.token), params: { remove: "1" }
    assert_nil crew.reload.home_resort

    cookies.delete("crew_#{crew.token}") # someone else's phone
    post crew_home_path(crew.token), params: { resort_slug: @vail.slug }
    assert_nil crew.reload.home_resort
  end

  test "the home mountain saves from what iOS autofill types, and says so; a name we can't match says that too" do
    post "/crew", params: { name: "Vail 2005", member_name: "Jo", pass: "epic" }
    crew = Crew.last
    post crew_home_path(crew.token), params: { resort_name: "#{@vail.name}, CO" }
    assert_equal @vail, crew.reload.home_resort
    follow_redirect!
    assert_select "p[role=status]", text: "#{@vail.name} is your crew's mountain."
    assert_select "p", text: "Our mountain"

    post crew_home_path(crew.token), params: { resort_name: "Nowhere Peak" }
    assert_equal @vail, crew.reload.home_resort # unchanged
    follow_redirect!
    assert_select "p[role=status]", text: /couldn't find "Nowhere Peak"/
    assert_select "details[open]"
  end

  test "an invite link previews as the crew picture and greets the friend by who invited them" do
    post "/crew", params: { name: "", member_name: "Jo", pass: "epic", resort_slug: @vail.slug }
    crew = Crew.last
    jo = crew.members.first
    cookies.delete("crew_#{crew.token}") # a friend opening the link
    get crew_page_path(crew.token, from: jo.id)
    assert_select "meta[property=?][content*=?]", "og:image", "/og/crews/#{crew.token}.png"
    assert_select "meta[property=?][content=?]", "og:image:width", "1080"
    assert_select "title", /Jo invited you to the Vail crew/
    assert_select "h1", "Vail crew"
    assert_select "p", text: "Our mountain"
    get crew_og_image_path(crew.token)
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "the crew list shows each crew's home mountain, like the crew page" do
    post "/crew", params: { name: "Vail Gang", member_name: "Jo", pass: "ikon", resort_slug: @vail.slug }
    get my_crews_path
    assert_select "li", text: /Vail Gang.*#{Regexp.escape(@vail.name)}/m
  end

  test "crew name fields remember this phone's first name, so a new invite is one tap" do
    get new_crew_path
    assert_select "input#member_name[data-controller=saved-name]"
    post "/crew", params: { name: "Tap Test", member_name: "Jo", pass: "epic" }
    crew = Crew.last
    cookies.delete("crew_#{crew.token}")
    get crew_page_path(crew.token)
    assert_select "input#member_name[data-controller=saved-name]"
  end

  test "with no trip coming up, the crew page turns this weekend at the crew's mountain into a trip in one tap" do
    post "/crew", params: { name: "", member_name: "Jo", pass: "epic", resort_slug: @vail.slug }
    crew = Crew.last
    get crew_page_path(crew.token)
    assert_select "#start-trip h2", /Vail/
    assert_select "#start-trip li", /Snow alerts for your dates/
    weekend = TripPlanner.date_options.first
    assert_difference -> { crew.trips.count } => 1 do
      post plan_trip_path, params: { resort: @vail.slug, starts_on: weekend.starts_on.iso8601, ends_on: weekend.ends_on.iso8601, crew: crew.token }
    end
    get crew_page_path(crew.token)
    assert_select "#start-trip", count: 0 # the trip card takes over
  end

  test "a crew of one leads with the invite; with a friend in, this weekend's trip card leads" do
    post "/crew", params: { name: "", member_name: "Jo", pass: "epic", resort_slug: @vail.slug }
    crew = Crew.last
    get crew_page_path(crew.token)
    assert_operator response.body.index('id="crew-invite"'), :<, response.body.index('id="start-trip"')
    crew.members.create!(member_token: "pal", name: "Pal")
    get crew_page_path(crew.token)
    assert_operator response.body.index('id="start-trip"'), :<, response.body.index('id="crew-invite"')
  end
end
