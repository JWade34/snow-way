require "test_helper"
require "minitest/mock"

class SitemapSubmitJobTest < ActiveJob::TestCase
  test "records a failed Google sitemap submit instead of raising" do
    store = ActiveSupport::Cache::MemoryStore.new
    Rails.stub(:cache, store) do
      Rails.env.stub(:production?, true) do
        SearchConsole.stub(:configured?, true) do
          SearchConsole.stub(:submit_sitemap, -> { raise "403 insufficient permission" }) { SitemapSubmitJob.perform_now }
        end
      end
      status = store.read(SitemapSubmitJob::STATUS_KEY)
      assert_equal false, status[:ok]
      assert_includes status[:error], "insufficient permission"
    end
  end

  test "submits the main sitemap and the temporary removal list to Google" do
    sent = []
    Rails.env.stub(:production?, true) do
      SearchConsole.stub(:configured?, true) do
        SearchConsole.stub(:submit_sitemap, ->(url = SearchConsole::SITEMAP) { sent << url }) { SitemapSubmitJob.perform_now }
      end
    end
    assert_equal [ SearchConsole::SITEMAP, SearchConsole::REMOVED_SITEMAP ], sent
  end
end
