require "test_helper"

class WeatherClosureTest < ActiveSupport::TestCase
  setup { Resort.sync_from_data_file! }

  test "every weather closure is a known resort with a date and a source" do
    slugs = Resort.pluck(:slug)
    Resort.weather_closures.each do |slug, days|
      assert_includes slugs, slug
      days.each do |d|
        assert_kind_of Date, d[:date], slug
        assert d[:source].to_s.start_with?("https://"), slug
        assert d[:note].present?, slug
      end
    end
  end

  test "a closure covers only its own day" do
    r = Resort.find_by(slug: "boreal")
    r.opening_status = "opened"
    Resort.stub(:weather_closures, { "boreal" => [ { date: Date.new(2026, 12, 30), note: "Closed.", source: "https://www.rideboreal.com/" } ] }) do
      day = Date.new(2026, 12, 30)
      assert r.weather_closure(day)
      refute r.open_today?(day)
      assert_equal "Closed today", r.season_status(day)[:label]
      summary = ResortSummary.new(r, as_of: day)
      assert_match "closed today", summary.status_sentence
      assert_match "Not today", summary.opening_answer
      assert_match "closed today for the storm", summary.send(:status_phrase)

      nxt = day + 1
      assert_nil r.weather_closure(nxt)
      assert r.open_today?(nxt)
      assert_equal "Open", r.season_status(nxt)[:label]
      assert_match "is open for the", ResortSummary.new(r, as_of: nxt).status_sentence
    end
  end
end
