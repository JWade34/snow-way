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
    denver = ClosestResorts.find("denver")
    skip "no drive data" unless denver.nearest
    get "/ski-resorts-near-denver"
    assert_response :success
    assert_select "h1", "Ski resorts near Denver"
    assert_select ".tldr", /within about 2.5 hours of Denver/
    assert_includes response.body, "What is the closest ski resort to Denver?"
    get "/closest-ski-resort-to-denver"
    assert_redirected_to "/ski-resorts-near-denver"
    get "/closest-ski-resort-to-dallas"
    assert_response :success
  end

  test "state pages take each resort's shortest drive from any of the state's cities" do
    texas = ClosestResorts.find("texas")
    skip "no drive data" unless texas.nearest
    best = texas.cities.filter_map { |c| ClosestResorts.times.dig(c, texas.nearest.resort.slug, "minutes") }.min
    assert_equal best, texas.nearest.minutes
  end
end
