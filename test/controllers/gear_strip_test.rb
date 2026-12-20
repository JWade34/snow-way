require "test_helper"

# Amazon gear rows and the comparison booking row (added 12/10 to lift affiliate clicks).
class GearStripTest < ActionDispatch::IntegrationTest
  test "a how-to guide shows a topic-matched Amazon row with the tag" do
    with_env("AMAZON_ASSOCIATE_TAG" => "snowway-20") do
      get guide_path("how-to-ski")
      assert_response :success
      assert_select "[data-placement=guide_gear] a[href*='amazon.com'][href*='snowway-20'][rel~=sponsored]", minimum: 3
    end
  end

  test "no Amazon row without an Amazon tag" do
    with_env("AMAZON_ASSOCIATE_TAG" => nil) do
      get guide_path("how-to-ski")
      assert_select "[data-placement=guide_gear]", 0
    end
  end

  test "resort page shows the small gear row near the top" do
    with_env("AMAZON_ASSOCIATE_TAG" => "snowway-20") do
      get resort_path(resorts(:vail))
      assert_select "[data-placement=resort_top_gear] a[href*='amazon.com']", minimum: 3
    end
  end

  test "busy pages show named reviewer picks with a reason and a guide link" do
    with_env("AMAZON_ASSOCIATE_TAG" => "snowway-20") do
      { "/where-is-it-snowing" => "snowing_gear", "/ikon-pass-resorts" => "pass_gear", resort_path(resorts(:vail)) => "resort_top_gear" }.each do |path, placement|
        get path
        assert_response :success
        assert_select "[data-placement=#{placement}] a[href*='amazon.com'][rel~=sponsored]", 4, path
        assert_select "[data-placement=#{placement}]", text: /Ignik hand warmers/
        assert_select "[data-placement=#{placement}] a", text: /See more ski gear on Amazon/
        assert_select "[data-placement=#{placement}] a[href^='/guides/']", 1, path
      end
    end
  end

  test "resort page shows a weather tip with a plain Amazon note when it's very cold" do
    vail = resorts(:vail)
    vail.snow_forecasts.where(forecast_date: Date.current).update_all(temp_low_f: -3)
    with_env("AMAZON_ASSOCIATE_TAG" => "snowway-20") do
      get resort_path(vail)
      assert_select "[data-placement=weather_tip] a[href*='amazon.com'][rel~=sponsored]", 1
      assert_select "[data-placement=weather_tip]", text: /heated socks \(Amazon\)/
    end
  end

  private

  def with_env(vars)
    old = vars.keys.to_h { |k| [ k, ENV[k] ] }
    vars.each { |k, v| ENV[k] = v }
    yield
  ensure
    old.each { |k, v| ENV[k] = v }
  end
end
