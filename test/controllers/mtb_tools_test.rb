require "test_helper"

class MtbToolsTest < ActionDispatch::IntegrationTest
  test "tire pressure starting points follow the sourced charts" do
    assert_equal({ front: 22, rear: 25 }, TirePressure.starting_point(weight_lb: 180, style: "trail")) # 81.6 kg: ENDURO 80-90 kg
    assert_equal({ front: 26, rear: 29 }, TirePressure.starting_point(weight_lb: 180, style: "trail", tubes: true)) # +4 for tubes
    assert_equal({ front: 12, rear: 15 }, TirePressure.starting_point(weight_lb: 120, style: "dh", wet: true)) # 54 kg: 14/17, -2 wet
    assert_equal({ front: 24, rear: 27 }, TirePressure.starting_point(weight_lb: 220, style: "trail")) # 99.8 kg: 90+ kg
    assert_equal({ front: 31, rear: 31 }, TirePressure.starting_point(weight_lb: 240, style: "xc")) # 108.9 kg: Michelin over 100 kg, 30.5
  end

  test "tire pressure page has the calculator, a no-JS chart, FAQ schema and sources" do
    get mtb_tire_pressure_path
    assert_response :success
    assert_select "h1", /tire pressure calculator/i
    assert_select "[data-controller=tire-pressure][data-tire-pressure-data-value]"
    assert_select "table td", text: "22 / 25"
    assert_select "script[type='application/ld+json']", text: /FAQPage/
    assert_select "a[href='https://enduro-mtb.com/en/what-mtb-tire-pressure/']"
    assert_includes response.body, "Never go above the maximum"
  end

  test "size chart maps height to frame size and brand sizes" do
    assert_equal({ size: "M", frame: "17 to 18 in" }, MtbSize.general(175))
    assert_equal "L", MtbSize.general(180)[:size]
    trek = MtbSize::BRANDS.find { |b| b[:key] == "trek" }[:sizes]
    assert_equal [ "M/L" ], MtbSize.matches(trek, 175)
    santa_cruz = MtbSize::BRANDS.find { |b| b[:key] == "santa_cruz" }[:sizes]
    assert_equal [ "M", "L" ], MtbSize.matches(santa_cruz, 175)
    assert_equal "5'9\"", MtbSize.ft_in(175)
  end

  test "size chart page has the calculator, brand tables, FAQ schema and sources" do
    get mtb_size_chart_path
    assert_response :success
    assert_select "h1", /size chart/i
    assert_select "[data-controller=mtb-size][data-mtb-size-data-value]"
    assert_select "table th", text: "M/L"
    assert_select "h3", text: /Giant Trance/
    assert_select "script[type='application/ld+json']", text: /FAQPage/
    assert_select "a[href='https://www.trekbikes.com/us/en_US/mountain_buyers_guide/size/']"
  end

  test "both tools are in the sitemap, llms.txt and the guides hub" do
    assert_includes SitePages.static_paths, "/mountain-bike-tire-pressure"
    assert_includes SitePages.static_paths, "/mountain-bike-size-chart"
    get "/llms.txt"
    assert_includes response.body, "https://snowway.app/mountain-bike-size-chart"
    get guides_path
    assert_select "a[href='/mountain-bike-tire-pressure']"
    assert_select "a[href='/mountain-bike-size-chart']"
  end
end
