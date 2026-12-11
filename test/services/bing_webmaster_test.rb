require "test_helper"

class BingWebmasterTest < ActiveSupport::TestCase
  test "site status sums the last 28 days of daily traffic and reads the newest crawl row" do
    ms = ->(date) { "/Date(#{date.to_time(:utc).to_i * 1000})/" }
    today = Date.new(2026, 12, 9)
    traffic = (0..34).map { |i| { "Date" => ms.(today - i), "Impressions" => 10, "Clicks" => 1 } }
    crawl = [ { "Date" => ms.(today - 1), "InIndex" => 600 }, { "Date" => ms.(today), "InIndex" => 669, "CrawledPages" => 43, "InLinks" => 10, "CrawlErrors" => 1 } ]
    bing = BingWebmaster.new
    bing.define_singleton_method(:call) { |m| m == "GetCrawlStats" ? crawl : traffic }

    status = bing.site_status

    assert_equal today, status["as_of"]
    assert_equal 669, status["in_index"]
    assert_equal 10, status["inlinks"]
    assert_equal 280, status["impressions_28d"]
    assert_equal 28, status["clicks_28d"]
  end
end
