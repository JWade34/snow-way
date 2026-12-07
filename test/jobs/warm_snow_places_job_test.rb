require "test_helper"
require "minitest/mock"

class WarmSnowPlacesJobTest < ActiveJob::TestCase
  test "refreshes the forecast for every place" do
    calls = []
    PlaceForecast.stub(:refresh, ->(lat, lon) { calls << [ lat, lon ]; [] }) do
      WarmSnowPlacesJob.new.stub(:sleep, nil) { |job| job.perform }
    end
    assert_equal SnowPlace.all.size, calls.size
  end
end
