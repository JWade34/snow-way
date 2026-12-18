require "test_helper"
require "minitest/mock"

class ResortsControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get resorts_url
    assert_response :success
  end

  test "show targets the snow forecast query with answer, FAQ and schema" do
    get resort_url(resorts(:vail))
    assert_response :success
    assert_select "title", /Vail Snow Report, Weather & 14-Day Forecast/
    assert_select "h1", /Snow Report, Weather & Forecast/
    assert_select "section", /ranks #2 of 3/
    assert_select "a[href=?]", resort_path(resorts(:breckenridge))

    ld = css_select('script[type="application/ld+json"]').map { |s| JSON.parse(s.text) }
    graph = ld.flat_map { |d| d["@graph"] || [ d ] }
    types = graph.map { |n| n["@type"] }
    assert_includes types, "SkiResort"
    assert_includes types, "FAQPage"
    assert_includes types, "BreadcrumbList"
    faq = graph.find { |n| n["@type"] == "FAQPage" }
    assert_equal "What is the snow report for Vail today?", faq["mainEntity"].first["name"]
  end

  test "stay page: dated booking links for any resort, noindex, bad dates fall back" do
    get stay_resort_url(resorts(:alyeska), checkin: (Date.current + 10).iso8601, checkout: (Date.current + 13).iso8601, adults: 4)
    assert_response :success
    assert_select "meta[name=robots][content=?]", "noindex, nofollow"
    assert_select "h1", /Places to stay near/
    assert_select "[data-placement=stay_page] a[rel~=sponsored]", minimum: 2
    assert_includes response.body, "checkin=#{(Date.current + 10).iso8601}"
    assert_includes response.body, "group_adults=4"
    get stay_resort_url(resorts(:vail), checkin: "1999-01-01", checkout: "nope")
    assert_response :success
    assert_select "[data-placement=stay_page] a[href*=?]", "checkin="
  end

  test "local's take box renders when Justin has notes for a resort" do
    LocalTake.stub(:for_resort, { take: "Test note.", tips: [ "Test tip." ] }.with_indifferent_access) do
      get resort_url(resorts(:vail))
    end
    assert_select "#local-take-heading", /Local's take on Vail/
    assert_select "section li", "Test tip."
  end

  test "where to stay page lists lodging areas with hotel searches and FAQ schema" do
    get where_to_stay_resort_url(resorts(:vail))
    assert_response :success
    assert_select "title", /Where to Stay in Vail/
    assert_select "h1", "Where to stay in Vail"
    assert_select "h3", "Lionshead Village"
    assert_select "a[href*='booking.com'][href*='Lionshead']"
    ld = css_select('script[type="application/ld+json"]').map { |s| JSON.parse(s.text) }
    graph = ld.flat_map { |d| d["@graph"] || [ d ] }
    faq = graph.find { |n| n["@type"] == "FAQPage" }
    assert_equal "Where should I stay in Vail?", faq["mainEntity"].first["name"]

    get resort_url(resorts(:vail))
    assert_select "a[href=?]", where_to_stay_resort_path(resorts(:vail))
  end

  test "where to stay 404s for resorts without lodging data" do
    get where_to_stay_resort_url(resorts(:alyeska))
    assert_response :not_found
  end

  test "ski boot size chart converts shoe sizes to mondopoint" do
    get ski_boot_size_chart_url
    assert_response :success
    assert_select "h1", /Ski boot size chart/
    assert_equal 27.0, SizeChart.mondo_from_us(9)
    assert_equal 25.0, SizeChart.mondo_from_us(8, womens: true)
  end

  test "state pages target best ski resorts in the state once there are three resorts" do
    get region_url("colorado")
    assert_select "h1", /Colorado ski resorts: snow report/

    Resort.create!(name: "Keystone", slug: "keystone", latitude: 39.6, longitude: -105.9, nearest_airport_code: "DEN",
                   state_province: "Colorado", country: "USA", elevation_base: 9280, elevation_summit: 12408, website_url: "https://www.keystoneresort.com")
    get region_url("colorado")
    assert_select "h1", /Best ski resorts in Colorado/
    assert_select "title", /Best Ski Resorts in Colorado/
  end

  test "states with their own best-resorts list target the ski report instead" do
    Resort.sync_from_data_file!
    get region_url("colorado")
    assert_select "h1", /Colorado ski report, conditions and snow forecast today/
    assert_select "title", /Colorado Ski Report & Snow Forecast/
    assert_includes response.body, "What are Colorado ski conditions this week?"
    assert_includes response.body, "/colorado-ski-forecast-this-weekend"
  end

  test "comparison, snowiest and lift ticket pages render" do
    Resort.create!(name: "Aspen Snowmass", slug: "aspen-snowmass", latitude: 39.2, longitude: -106.9, nearest_airport_code: "ASE",
                   state_province: "Colorado", country: "USA", elevation_base: 8104, elevation_summit: 12510, website_url: "https://www.aspensnowmass.com")
    get comparison_url("aspen-vs-vail")
    assert_response :success
    assert_select "h1", /Aspen Snowmass vs Vail/
    get comparisons_url
    assert_select "a[href=?]", comparison_path("aspen-vs-vail")
    get snowiest_resorts_url
    assert_response :success
    get lift_tickets_resort_url(resorts(:vail))
    assert_response :success
    assert_select "h1", /Vail lift tickets/
    assert_select "h2", /How Vail's price compares/
    get lift_tickets_resort_url(resorts(:alyeska))
    assert_response :not_found
  end

  test "best-time pages without station data or search visits stay live but leave search" do
    r = resorts(:alyeska)
    Resort.instance_variable_set(:@best_time_search_slugs, Set.new)
    get best_time_resort_url(r)
    assert_response :success
    if r.best_time_in_search?
      assert_select "meta[name=robots][content^=index]"
    else
      assert_select "meta[name=robots][content=?]", "noindex, follow"
      assert_not_includes SitePages.resort_paths([ r ]), "/resorts/#{r.slug}/best-time-to-ski"
      get "/sitemap.xml"
      assert_not_includes response.body, "/resorts/#{r.slug}/best-time-to-ski"
    end
  ensure
    Resort.instance_variable_set(:@best_time_search_slugs, nil)
  end

  test "atom feed lists guides" do
    get "/feed.xml"
    assert_response :success
    assert_equal "application/atom+xml", response.media_type
    assert_includes response.body, "https://snowway.app/guides/how-to-ski"
  end

  test "getting there route pages render with drive times and FAQ" do
    get "/getting-there"
    assert_response :success
    pages = RoutePage.all
    assert pages.any?, "fixtures should cover at least one route"
    pages.each do |page|
      get "/getting-there/#{page.slug}"
      assert_response :success
      assert_includes response.body, "#{page.title} FAQ"
    end
    get "/getting-there/nowhere-to-nothing"
    assert_response :not_found
  end

  test "share cards render for route, month and study pages and refuse unknown paths" do
    [ "/getting-there/#{RoutePage.all.first.slug}", "/best-places-to-ski-in-december", "/powder-day-odds" ].each do |path|
      get "/og/page.png", params: { path: path }
      assert_response :success
      assert_equal "image/png", response.media_type
    end
    get "/og/page.png", params: { path: "/anything-else" }
    assert_response :not_found
  end

  test "the app page link preview is its own live card" do
    get "/app"
    assert_match %r{<meta property="og:image" content="https://snowway.app/og/app.png\?d=\d{8}[a-z]?"}, response.body
    get "/og/app.png"
    assert_response :success
    assert_equal "image/png", response.media_type
  end

  test "pass guide and mountain collective pages render" do
    PassGuide.all.each do |g|
      get g.path
      assert_response :success
      assert_includes response.body, g.name
    end
    get "/mountain-collective-resorts"
    assert_response :success
  end

  test "best ski resorts lists rank resorts and unknown scopes 404" do
    BestResorts.all.each do |list|
      get list.path
      assert_response :success
      assert_includes response.body, list.ranked.first[0].name
    end
    get "/best-ski-resorts-in-narnia"
    assert_response :not_found
  end

  test "best places to ski by month pages render for each ski month" do
    SkiMonth.all.each do |month|
      get "/best-places-to-ski-in-#{month.slug}"
      assert_response :success
      assert_includes response.body, "Best places to ski in #{month.name}"
    end
    get "/best-places-to-ski-in-july"
    assert_response :not_found
  end
end
