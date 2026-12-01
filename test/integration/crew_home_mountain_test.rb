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
    assert_match "Join our #{crew.name} crew on SnowWay", crew.invite_text("https://snowway.app/crew/x", crew.lead)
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
end
