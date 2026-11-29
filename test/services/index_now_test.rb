require "test_helper"
require "minitest/mock"

class IndexNowTest < ActiveSupport::TestCase
  test "submit_daily does nothing outside production" do
    assert_not IndexNow.submit_daily([ "https://snowway.app/" ])
  end

  test "forecast urls: every resort on Mondays, only resorts with snow coming on other days" do
    monday = Date.new(2026, 11, 30)
    urls = SitePages.forecast_urls(monday)
    assert_includes urls, "https://snowway.app/resorts/vail"
    assert_includes urls, "https://snowway.app/where-is-it-snowing"
    assert urls.all? { |u| u.start_with?("https://snowway.app/") }

    tuesday = monday + 1
    Resort.stub(:projected_totals, { resorts(:vail).id => 8.0, resorts(:alyeska).id => 1.0 }) do
      urls = SitePages.forecast_urls(tuesday)
      assert_includes urls, "https://snowway.app/resorts/vail"
      assert_not_includes urls, "https://snowway.app/resorts/alyeska"
      assert_includes urls, "https://snowway.app/where-is-it-snowing"
    end
  end

  test "submit_new does nothing outside production" do
    assert_not IndexNow.submit_new([ "https://snowway.app/" ])
  end

  test "IndexNowJob runs without error outside production" do
    assert_nothing_raised { IndexNowJob.perform_now }
  end
end
