require "test_helper"
require "minitest/mock"

class IndexStatusJobTest < ActiveJob::TestCase
  Console = Struct.new(:asked, :answer) do
    def inspect_path(path)
      asked << path
      answer.call(path)
    end
  end

  def run_with(answer, limit: 3)
    console = Console.new([], answer)
    SearchConsole.stub(:configured?, true) { SearchConsole.stub(:new, console) { IndexStatusJob.perform_now(limit: limit) } }
    console.asked
  end

  test "saves Google's answer, core pages first, and skips pages checked today" do
    crawl = Time.utc(2026, 12, 26)
    answer = ->(_) { { verdict: "NEUTRAL", coverage_state: "Crawled - currently not indexed", indexing_state: nil, last_crawled_at: crawl } }
    first = run_with(answer)
    assert first.all? { |p| GoogleCore.include?(p) }
    assert_equal 3, IndexStatus.count
    summary = IndexStatus.summary
    assert_equal 3, summary[:core][:reread_and_refused]
    assert_equal first.sort, summary[:core_reread_and_refused].map { |r| r[:path] }.sort
    assert_empty first & run_with(answer)
  end

  test "stops when Google's daily limit is reached" do
    asked = run_with(->(_) { raise Google::Apis::RateLimitError.new("quota", status_code: 429) }, limit: 30)
    assert_equal IndexStatusJob::AT_ONCE, asked.size
    assert_equal 0, IndexStatus.count
  end
end
