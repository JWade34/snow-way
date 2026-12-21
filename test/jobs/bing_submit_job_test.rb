require "test_helper"
require "minitest/mock"

class BingSubmitJobTest < ActiveJob::TestCase
  test "next batch puts pages with the most Google impressions first and skips ones sent in the last 30 days" do
    paths = SitePages.all_paths
    top, second, recent = paths.last(3)
    SearchStat.create!(date: 2.days.ago.to_date, source: "google", page: top, query: "", impressions: 900, clicks: 1)
    SearchStat.create!(date: 2.days.ago.to_date, source: "google", page: second, query: "", impressions: 500, clicks: 1)
    SearchStat.create!(date: 2.days.ago.to_date, source: "google", page: recent, query: "", impressions: 800, clicks: 1)
    sent = { SitePages.url(recent) => 3.days.ago.to_date.to_s, SitePages.url(second) => 40.days.ago.to_date.to_s }

    batch = BingSubmitJob.next_batch(sent, limit: 2)

    assert_equal [ SitePages.url(top), SitePages.url(second) ], batch
  end

  test "remembers what it sent and records a failure instead of raising" do
    store = ActiveSupport::Cache::MemoryStore.new
    Rails.stub(:cache, store) do
      Rails.env.stub(:production?, true) do
        BingWebmaster.stub(:configured?, true) do
          ok = Minitest::Mock.new
          ok.expect(:submission_quota, 100)
          ok.expect(:submit_urls, true) { |urls| urls.size == BingSubmitJob::DAILY_LIMIT }
          BingWebmaster.stub(:new, ok) { BingSubmitJob.perform_now }
          ok.verify
          assert_equal BingSubmitJob::DAILY_LIMIT, store.read(BingSubmitJob::SENT_KEY).size
          assert store.read(BingSubmitJob::STATUS_KEY)["ok"]

          failing = Object.new
          def failing.submission_quota = 100
          def failing.submit_urls(_) = raise("Bing SubmitUrlBatch HTTP 400: quota")
          BingWebmaster.stub(:new, failing) { BingSubmitJob.perform_now }
          assert_equal false, store.read(BingSubmitJob::STATUS_KEY)["ok"]
          assert_equal BingSubmitJob::DAILY_LIMIT, store.read(BingSubmitJob::SENT_KEY).size

          partial = Minitest::Mock.new
          partial.expect(:submission_quota, 7)
          partial.expect(:submit_urls, true) { |urls| urls.size == 7 }
          BingWebmaster.stub(:new, partial) { BingSubmitJob.perform_now }
          partial.verify
          assert_equal BingSubmitJob::DAILY_LIMIT + 7, store.read(BingSubmitJob::SENT_KEY).size

          used_up = Object.new
          def used_up.submission_quota = 0
          BingWebmaster.stub(:new, used_up) { BingSubmitJob.perform_now }
          assert_equal 0, store.read(BingSubmitJob::STATUS_KEY)["sent"]
          assert store.read(BingSubmitJob::STATUS_KEY)["ok"]

          month_used = Object.new
          def month_used.submission_quota = 0
          def month_used.monthly_submission_quota = 0
          BingWebmaster.stub(:new, month_used) { BingSubmitJob.perform_now }
          assert_equal 0, store.read(BingSubmitJob::STATUS_KEY)["monthly_left"]
          assert_includes store.read(BingSubmitJob::STATUS_KEY)["note"], "monthly quota left: 0"
        end
      end
    end
  end
end
