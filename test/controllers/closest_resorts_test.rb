require "test_helper"

class ClosestResortsTest < ActionDispatch::IntegrationTest
  setup do
    slugs = ClosestResorts.times.values.flat_map(&:keys).uniq
    YAML.load_file(Rails.root.join("db/resorts.yml")).select { |r| slugs.include?(r["slug"]) }.each do |r|
      Resort.find_or_create_by!(slug: r["slug"]) { |x| x.assign_attributes(r.slice(*Resort.column_names).except("id")) }
    end
  end

  test "closest pages answer with a drive time and list resorts in drive-time order" do
    ClosestResorts.all.select(&:nearest).reject(&:near?).each do |place|
      get place.path
      assert_response :success, place.slug
      assert_select "h1", "Closest ski resort to #{place.name}"
      assert_select ".tldr", /The closest ski resort to #{place.name} is #{Regexp.escape(place.nearest.resort.name)}/
      assert_equal place.stops.map(&:minutes), place.stops.map(&:minutes).sort
    end
    get "/closest-ski-resort-to-nowhere"
    assert_response :not_found
  end

  test "big-city pages live at ski-resorts-near-<city>, list nearby resorts, and the closest-to URL redirects there" do
    city = ClosestResorts.find("st-louis")
    skip "no drive data" unless city.nearest
    get "/ski-resorts-near-st-louis"
    assert_response :success
    assert_select "h1", "Ski resorts near St. Louis"
    assert_includes response.body, "What is the closest ski resort to St. Louis?"
    get "/closest-ski-resort-to-st-louis"
    assert_redirected_to "/ski-resorts-near-st-louis"
    get "/closest-ski-resort-to-denver"
    assert_redirected_to "/ski-resorts-near/denver"
    get "/closest-ski-resort-to-dallas"
    assert_response :success
  end

  test "state pages take each resort's shortest drive from any of the state's cities" do
    texas = ClosestResorts.find("texas")
    skip "no drive data" unless texas.nearest
    best = texas.cities.filter_map { |c| ClosestResorts.times.dig(c, texas.nearest.resort.slug, "minutes") }.min
    assert_equal best, texas.nearest.minutes
  end

  test "a near city with an older hub page redirects there; cities without one keep their own page" do
    get "/ski-resorts-near-denver"
    assert_redirected_to "/ski-resorts-near/denver"
    assert_response :moved_permanently
    get "/ski-resorts-near-colorado-springs"
    assert_response :success
    assert_select "table caption", /Colorado Springs/
    refute_includes SitePages.all_paths, "/ski-resorts-near-denver"
  end

  test "warm-city pages show sourced nonstop flights to ski airports" do
    skip "no drive data" unless ClosestResorts.find("houston").nearest
    get "/closest-ski-resort-to-houston"
    assert_response :success
    assert_select "#fly", /Flying to ski from Houston/
    assert_select "table caption", /Nonstop flights from Houston/
    assert_includes response.body, "Can you fly nonstop from Houston to a ski resort?"
    assert SkiFlights.data["routes"].all? { |r| r["source"].to_s.start_with?("http") }
    get "/ski-resorts-near-chicago"
    assert_select "#fly", false
  end
end
