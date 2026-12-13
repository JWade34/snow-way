require "test_helper"

class SnowpackPageTest < ActionDispatch::IntegrationTest
  test "renders with no station readings" do
    get snowpack_url
    assert_response :success
    assert_select "h1", "Ski resort snowpack today"
    assert_select ".tldr", /No fresh station readings/
    assert_select "#alert-form"
    assert_select "table", count: 0
    css_select('script[type="application/ld+json"]').each { |s| JSON.parse(s.text) }
  end

  test "answers with the deepest SNOTEL snowpack, state tables and NRCS percent of median" do
    today = Date.current
    vail, alyeska, breck = resorts(:vail), resorts(:alyeska), resorts(:breckenridge)
    SnowObservation.create!(resort: vail, observed_on: today - 2, source: "snotel", station_id: "842:CO:SNTL", snow_depth_in: 30, swe_in: 6.0, median_swe_in: 5.0)
    SnowObservation.create!(resort: vail, observed_on: today - 1, source: "snotel", station_id: "842:CO:SNTL", snow_depth_in: 34, swe_in: 6.4, median_swe_in: 5.2)
    SnowObservation.create!(resort: alyeska, observed_on: today - 1, source: "snotel", station_id: "1103:AK:SNTL", snow_depth_in: 20, swe_in: 4.0, median_swe_in: 8.0)
    SnowObservation.create!(resort: breck, observed_on: today - 1, source: "noaa", station_id: "050909", snow_depth_in: 50, new_snow_in: 2.0)
    stale = Resort.create!(name: "Stale Peak", slug: "stale-peak", latitude: 39.2, longitude: -106.9, nearest_airport_code: "ASE",
                           state_province: "Colorado", country: "USA", elevation_base: 8104, elevation_summit: 12510, website_url: "https://example.com")
    SnowObservation.create!(resort: stale, observed_on: today - 10, source: "snotel", station_id: "x", snow_depth_in: 99)

    get snowpack_url
    assert_response :success
    # The NOAA reading is deeper but is never ranked with SNOTEL: Vail leads.
    assert_select ".tldr", /Vail has the deepest ski resort snowpack SnowWay tracks: 34 inches at the Vail Mountain SNOTEL station/
    assert_select "#colorado h2", "Colorado snowpack today"
    assert_select "#alaska h2", "Alaska snowpack today"
    assert_select "#colorado tbody tr", 2
    assert_select "#colorado tbody tr:first-child th", /Vail/ # SNOTEL first, NOAA after
    assert_select "#colorado td", "123%" # 6.4 / 5.2
    assert_select "#colorado td", "4\"" # SNOTEL new snow = depth rise since yesterday
    assert_select "a[href=?]", "https://wcc.sc.egov.usda.gov/nwcc/site?sitenum=842"
    assert_no_match(/Stale Peak/, response.body)
    assert_select "a[href=?]", resort_path(vail)
    assert_select "nav a[href='#colorado']"
    assert_match "What is the snowpack in Colorado today?", response.body
    assert_select "title", /Ski Resort Snowpack Today/
    assert_select "meta[name=description][content*=?]", "Vail has the deepest ski resort snowpack"
    graph = css_select('script[type="application/ld+json"]').map { |s| JSON.parse(s.text) }.flat_map { |j| j["@graph"] || [ j ] }
    dataset = graph.find { |n| n["@type"] == "Dataset" }
    assert_equal (today - 1).iso8601, dataset["temporalCoverage"]
    assert graph.any? { |n| n["@type"] == "FAQPage" }
    assert graph.any? { |n| n["@type"] == "WebPage" && n["dateModified"] == (today - 1).iso8601 }
  end

  test "percent of median waits for 3 rated stations before calling snowpack above or below normal" do
    SnowObservation.create!(resort: resorts(:vail), observed_on: Date.current, source: "snotel", station_id: "842:CO:SNTL", snow_depth_in: 10, swe_in: 0.5, median_swe_in: 0.6)
    get snowpack_url
    assert_select "th", { text: "vs median", count: 0 } # median under 1 inch: no percent shown
    assert_no_match "Is snowpack above or below normal", response.body
  end

  test "quotable normal line, state cards and furthest-behind answer once 3 stations are rated" do
    today = Date.current
    extra = %w[aspen-x copper-x].map do |slug|
      Resort.create!(name: slug.titleize, slug:, latitude: 39.2, longitude: -106.9, nearest_airport_code: "ASE", state_province: "Colorado",
                     country: "USA", elevation_base: 8104, elevation_summit: 12510, website_url: "https://example.com")
    end
    # pct: 150, 80, 50 at three different stations; Alaska has one station, so it gets no card.
    [ [ resorts(:vail), "842:CO:SNTL", 6.0, 4.0 ], [ extra[0], "1:CO:SNTL", 4.0, 5.0 ], [ extra[1], "2:CO:SNTL", 3.0, 6.0 ], [ resorts(:alyeska), "1103:AK:SNTL", 9.0, 9.0 ] ].each do |r, st, swe, med|
      SnowObservation.create!(resort: r, observed_on: today, source: "snotel", station_id: st, snow_depth_in: swe * 4, swe_in: swe, median_swe_in: med)
    end

    get snowpack_url
    assert_select ".tldr", /The middle resort of the 4 that SnowWay tracks is at 100% of median; 2 at or above, 2 below\./
    assert_select "#by-state-heading", "Snowpack by state"
    assert_select "a[href='#colorado'] .text-amber-300", "80%"
    assert_select "a[href='#alaska'] .text-xl", count: 0
    assert_match "What does percent of median snowpack mean?", response.body
    assert_match(/Which ski resorts are furthest behind on snowpack\?.*Copper X \(50% of median/m, response.body)
    assert_select "a[href=?]", SnowpackReport::NRCS_MAP_URL
    # The email box still comes before the state tables.
    assert_operator response.body.index('id="alert-form"'), :<, response.body.index('id="alaska"')
  end

  test "region page links to its state's snowpack" do
    SnowObservation.create!(resort: resorts(:vail), observed_on: Date.current, source: "snotel", station_id: "842:CO:SNTL", snow_depth_in: 10, swe_in: 2.0)
    get region_url("colorado")
    assert_select "a[href=?]", snowpack_path(anchor: "colorado")
  end
end
