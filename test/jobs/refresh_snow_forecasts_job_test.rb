require "test_helper"
require "minitest/mock"

class RefreshSnowForecastsJobTest < ActiveJob::TestCase
  test "a resort that fails once is retried in the same run" do
    vail = resorts(:vail)
    calls = Hash.new(0)
    flaky = ->(resort) {
      calls[resort.id] += 1
      raise "429 Too Many Requests" if resort == vail && calls[resort.id] == 1
    }
    job = RefreshSnowForecastsJob.new
    job.stub(:sleep, nil) do
      SnowForecast.stub(:refresh_forecasts_for!, flaky) { job.perform([ vail.id, resorts(:breckenridge).id ]) }
    end
    assert_equal 2, calls[vail.id]
    assert_equal 1, calls[resorts(:breckenridge).id]
  end
end
