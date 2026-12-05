require "test_helper"
require "rake"

class SiteChangeTest < ActiveSupport::TestCase
  def stats(path, range, impressions:, clicks:, position: 8.0)
    SearchStat.store!(range.map { |d| { date: d, source: "google", page: path, query: "", clicks: clicks, impressions: impressions, position: position } })
  end

  test "guard skips pages without enough data and protects winners" do
    assert_equal :blocked, ChangeGuard.decide("/resorts/vail").verdict

    stats("/resorts/vail", (Date.current - 56)..(Date.current - 1), impressions: 40, clicks: 2, position: 2.0)
    assert_equal :approval, ChangeGuard.decide("/resorts/vail").verdict

    stats("/resorts/alyeska", (Date.current - 56)..(Date.current - 1), impressions: 20, clicks: 0, position: 9.0)
    assert ChangeGuard.decide("/resorts/alyeska").auto?
  end

  test "low-traffic title change goes live as an override, then reverts when it underperforms similar pages" do
    stats("/resorts/alyeska", (Date.current - 56)..(Date.current - 1), impressions: 20, clicks: 1, position: 9.0)
    change = SiteChange.propose!(path: "/resorts/alyeska", kind: "title", value: "Alyeska Snow Report: Alaska Powder Forecast | SnowWay", reason: "test")
    assert_equal "live", change.status
    assert_equal "Alyeska Snow Report: Alaska Powder Forecast | SnowWay", SeoOverride.for_path("/resorts/alyeska").title

    start = change.applied_at.to_date
    before = (start - 28)..(start - 1)
    after = start..(start + 27)
    stats("/resorts/alyeska", after, impressions: 20, clicks: 0)            # page lost clicks
    stats("/resorts/breckenridge", before, impressions: 30, clicks: 1)      # control stayed flat
    stats("/resorts/breckenridge", after, impressions: 30, clicks: 1)

    change.update!(evaluate_on: Date.current)
    travel_to(start + 35) { change.evaluate! }
    assert_equal "reverted", change.reload.status
    assert_nil SeoOverride.for_path("/resorts/alyeska")
  end

  test "a change that holds up against similar pages is kept" do
    stats("/resorts/alyeska", (Date.current - 56)..(Date.current - 1), impressions: 20, clicks: 1, position: 9.0)
    change = SiteChange.propose!(path: "/resorts/alyeska", kind: "description", value: "Alyeska snow report with the 7-day and 14-day forecast, new snow totals, and conditions for Girdwood, Alaska.", reason: "test")
    start = change.applied_at.to_date
    stats("/resorts/alyeska", start..(start + 27), impressions: 25, clicks: 2)
    travel_to(start + 35) { change.evaluate! }
    assert_equal "kept", change.reload.status
    assert SeoOverride.for_path("/resorts/alyeska").description.present?
  end

  test "an AI-citation change goes live on a page with no search data and is judged by the citation check" do
    assert_equal :blocked, ChangeGuard.decide("/compare/aspen-vs-vail").verdict
    assert ChangeGuard.decide("/compare/aspen-vs-vail", goal: "citation").auto?

    q = "aspen vs vail which is better"
    AiCitationCheck.create!(checked_on: Date.new(2026, 11, 29), engine: "perplexity", query: q, cited: false)
    change = SiteChange.propose!(path: "/compare/aspen-vs-vail", kind: "content", reason: "test", goal: "citation", questions: [ q ], shipped_on: "2026-11-29")
    assert_equal "live", change.status
    assert_equal Date.new(2026, 11, 29), change.applied_at.to_date
    assert change.citation?

    travel_to(Date.new(2027, 1, 1)) { change.evaluate! }
    assert_equal "live", change.reload.status # no check since the change yet
    assert_equal Date.new(2027, 1, 8), change.evaluate_on

    AiCitationCheck.create!(checked_on: Date.new(2027, 1, 3), engine: "perplexity", query: q, cited: true)
    AiCitationCheck.create!(checked_on: Date.new(2027, 1, 3), engine: "gemini", query: q, cited: false)
    travel_to(Date.new(2027, 1, 8)) { change.evaluate! }
    assert_equal "kept", change.reload.status
    assert_equal [ 0, 1 ], change.result.values_at("citations_before", "citations_after")
  end

  test "apply_proposals gives a skipped entry a second look once it's marked as a citation change" do
    Rails.application.load_tasks unless Rake::Task.task_defined?("seo:apply_proposals")
    entry = YAML.load_file(Rails.root.join("db/seo_proposals.yml")).find { |p| p["path"] == "/compare/aspen-vs-vail" && p["goal"] == "citation" }
    skipped = SiteChange.create!(path: entry["path"], kind: entry["kind"], after_value: entry["value"], reason: entry["reason"],
                                 status: "skipped", result: { "guard" => "not enough data" })
    assert_output(/live: content \/compare\/aspen-vs-vail/) { Rake::Task["seo:apply_proposals"].execute }
    skipped.reload
    assert_equal "live", skipped.status
    assert_equal [ "aspen vs vail which is better" ], skipped.questions
    assert_equal SiteChange.where(path: entry["path"]).count, 1
  end
end
