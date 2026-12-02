require "test_helper"

class AiTrendsTest < ActiveSupport::TestCase
  def check(on, engine, cited, url: nil, error: nil)
    AiCitationCheck.create!(checked_on: on, engine: engine, query: "vail snow forecast", cited: cited,
                            snowway_urls: url ? [ url ] : [], error: error)
  end

  test "wins and losses come from consecutive weekly checks, errors never count as a loss" do
    d = Date.new(2026, 11, 1)
    SiteChange.create!(path: "/resorts/vail", kind: "title", status: "live", applied_at: d + 3)
    check(d, "perplexity", false)
    check(d + 7, "perplexity", true, url: "https://snowway.app/resorts/vail")
    check(d + 14, "perplexity", false, error: "timeout")
    check(d + 21, "perplexity", true, url: "https://snowway.app/resorts/vail")
    check(d + 7, "gemini", true, url: "https://snowway.app/resorts/vail")
    check(d + 14, "gemini", false)

    events = AiTrends.citation_events
    assert_equal [ [ :lost, "gemini", d + 14 ], [ :gained, "perplexity", d + 7 ] ], events.map { |e| [ e.kind, e.engine, e.on ] }
    assert_equal "/resorts/vail", events.last.path
    assert_equal [ "title" ], events.last.changes.map(&:kind)
  end

  test "pages are ranked by the change in AI visits week over week" do
    today = Date.current
    AiReferral.create!(visited_on: today - 1, source: "chatgpt", path: "/a", visits: 9)
    AiReferral.create!(visited_on: today - 8, source: "chatgpt", path: "/a", visits: 2)
    AiReferral.create!(visited_on: today - 8, source: "perplexity", path: "/b", visits: 3)
    trends = AiTrends.page_trends(today)
    assert_equal [ "/a", "/b" ], trends.map(&:path)
    assert_equal [ 7, -3 ], trends.map(&:delta)
  end
end
