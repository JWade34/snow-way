require "test_helper"

class AffiliatePlacementsTest < ActiveSupport::TestCase
  test "counts clicks by box this week, last week and over 28 days, with merchants and top pages" do
    AffiliateClick.create!(page_path: "/resorts/vail", merchant: "amazon", placement: "resort_top_gear", created_at: 2.days.ago)
    AffiliateClick.create!(page_path: "/resorts/vail", merchant: "amazon", placement: "resort_top_gear", created_at: 10.days.ago)
    AffiliateClick.create!(page_path: "/compare/a-vs-b", merchant: "lodging", placement: "compare_book", created_at: 1.day.ago)
    AffiliateClick.create!(page_path: "/old", merchant: "amazon", placement: nil, created_at: 1.day.ago)

    rows = GrowthReport.affiliate_placements.index_by { |r| r[:placement] }
    top = rows.fetch("resort_top_gear")
    assert_equal [ 1, 1, 2 ], top.values_at(:clicks_7d, :clicks_prev_7d, :clicks_28d)
    assert_equal({ "amazon" => 2 }, top[:merchants_28d])
    assert_equal "/resorts/vail", top[:top_pages_28d].first[:path]
    assert_equal 1, rows.fetch("compare_book")[:clicks_7d]
    assert_equal 2, rows.size
  end
end
