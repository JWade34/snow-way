require "test_helper"

class SnowmobileRentalsTest < ActionDispatch::IntegrationTest
  test "hub answers cost and license questions; every town page lists operators with official links" do
    skip "no data" if SnowmobileTown.all.empty?
    get snowmobile_rentals_path
    assert_response :success
    assert_select "h1", /Snowmobile rentals/
    assert_select "script[type='application/ld+json']", text: /How much does it cost to rent a snowmobile/
    SnowmobileTown.all.each do |t|
      get t.path
      assert_response :success, t.slug
      assert_select "h1", "#{t.heading.sub(/\A./, &:upcase)} in #{t.name}"
      t.operators.each { |o| assert_select "a[href='#{o["url"]}']", minimum: 1 }
      assert_no_match(/research_notes|fetch|403/, response.body[/<main.*<\/main>/m], t.slug)
    end
    get "/snowmobile-rentals/nowhere"
    assert_response :not_found
  end

  test "town pages stay out of the sitemap (out of search since 12/20)" do
    get "/sitemap.xml"
    SnowmobileTown.all.each { |t| refute response.body.include?("https://snowway.app#{t.path}<"), t.slug }
  end
end
