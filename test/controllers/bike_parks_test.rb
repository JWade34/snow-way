require "test_helper"

class BikeParksTest < ActionDispatch::IntegrationTest
  def park(data = {})
    BikePark.new("test-park", {
      "name" => "Test Bike Park", "town" => "Testville", "state" => "Colorado", "country" => "USA", "status" => "open",
      "season_year" => 2026, "season" => { "opens" => "2026-06-12", "closes" => "2026-09-13" }, "lifts" => 2, "vertical_ft" => 1500,
      "trails" => { "total" => 30, "green" => 5, "blue" => 12, "black" => 10, "double_black" => 3 },
      "lift_ticket" => { "adult_day" => 79, "currency" => "USD" }, "latitude" => 39.9, "longitude" => -105.8
    }.merge(data))
  end

  test "summary answers size, price and season in plain sentences" do
    s = park.summary
    assert_includes s, "Test Bike Park is a lift-served mountain bike park in Testville, Colorado."
    assert_includes s, "It has 30 trails and 1,500 feet of vertical."
    assert_includes s, "Bikes ride 2 lifts."
    assert_includes s, "An adult day ticket was $79 in 2026."
    assert_includes s, "The 2026 season ran June 12 to September 13."
    assert_includes park("access" => "shuttle").summary, "shuttle-served"
    assert_equal "C$65", park("country" => "Canada", "lift_ticket" => { "adult_day" => 65, "currency" => "CAD" }).day_price_text
  end

  test "unknown facts stay out instead of showing blanks" do
    p = park("trails" => nil, "lift_ticket" => nil, "season" => nil, "lifts" => nil, "vertical_ft" => nil)
    assert_equal "Test Bike Park is a lift-served mountain bike park in Testville, Colorado.", p.summary
    assert_nil p.day_price_text
    assert_empty p.level_counts
  end

  test "lodging links use a mid-July Friday" do
    d = BikePark.summer_checkin(Date.new(2026, 11, 29))
    assert_equal 5, d.wday
    assert_equal 2027, d.year
    assert_equal 7, d.month
  end

  test "hub, near me, state and park pages render with schema" do
    skip "no bike park data" if BikePark.all.empty?
    get bike_parks_path
    assert_response :success
    assert_select "h1", /Bike parks in the US and Canada/
    assert_select "script[type='application/ld+json']", text: /ItemList/
    BikePark.all.first(5).each { |p| assert_select "a[href='#{p.path}']" }

    get bike_parks_near_me_path
    assert_response :success
    assert_select "[data-controller=bike-nearby][data-bike-nearby-parks-value]"

    BikePark.all.each do |p|
      get p.path
      assert_response :success, p.slug
      assert_select "h1", /#{Regexp.escape(p.name)}/
      assert_select ".tldr", /#{Regexp.escape(p.name)}/
      assert_select "script[type='application/ld+json']", text: /SportsActivityLocation/
    end

    BikePark.states.each_key do |s|
      get bike_parks_state_path(state: BikePark.state_slug(s))
      assert_response :success, s
      assert_select "h1", "Bike parks in #{s}"
    end
  end

  test "parks that aren't bike parks get no page, and no park page is in the sitemap (out of search since 12/20)" do
    skip "no bike park data" if BikePark.all.empty?
    closed = BikePark.data.find { |_, d| d["status"] != "open" }&.first
    if closed
      get "/bike-parks/#{closed}"
      assert_response :not_found
    end
    get "/sitemap.xml"
    BikePark.all.each { |p| refute response.body.include?("https://snowway.app#{p.path}<"), p.slug }
  end

  test "resort page links to its bike park" do
    p = BikePark.all.find(&:resort)
    skip "no resort bike park" unless p
    Resort.find_or_create_by!(slug: p.resort_slug) { |r| r.assign_attributes(name: p.resort_slug.titleize, latitude: p.latitude, longitude: p.longitude) } unless p.resort
    get resort_path(p.resort)
    assert_select "a[href='#{p.path}']"
  end
end
