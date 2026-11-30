require "test_helper"

class NightSkiingTest < ActionDispatch::IntegrationTest
  setup do
    YAML.load_file(Rails.root.join("db/resorts.yml")).select { |r| NightSkiing.slugs.include?(r["slug"]) }.each do |r|
      Resort.find_or_create_by!(slug: r["slug"]) { |x| x.assign_attributes(r.slice(*Resort.column_names).except("id")) }
    end
  end

  test "hub and state pages list only resorts that run night skiing" do
    skip "no night skiing data" if NightSkiing.slugs.empty?
    get night_skiing_path
    assert_response :success
    assert_select "h1", /Night skiing/
    assert_select "[data-controller=bike-nearby][data-bike-nearby-base-value='/resorts/']"
    NightSkiing.all.each { |e| assert_select "a[href='/resorts/#{e.resort.slug}']" }
    no = NightSkiing.data.find { |_, d| d["night_skiing"] == false }&.first
    assert_select "a[href='/resorts/#{no}']", false if no
    NightSkiing.states.each_key do |s|
      get night_skiing_state_path(state: NightSkiing.state_slug(s))
      assert_response :success
      assert_select "h1", "Night skiing in #{s}"
    end
  end

  test "cheapest uses only comparable regular-season prices" do
    r = Resort.new(slug: "loveland")
    skip unless LiftTickets.for(r)
    assert_equal LiftTickets.for(r)["adult_day_regular"]&.to_f, LiftTickets.regular(r)
  end
end
