require "test_helper"
require "minitest/mock"

class WarmSnowPlacesJobTest < ActiveJob::TestCase
  test "refreshes the forecast for every place, detailed for cities and weather towns" do
    calls, detailed = [], []
    PlaceForecast.stub(:refresh, ->(lat, lon) { calls << [ lat, lon ]; [] }) do
      PlaceForecast.stub(:refresh_detailed, ->(lat, lon) { detailed << [ lat, lon ]; nil }) do
        WarmSnowPlacesJob.new.stub(:sleep, nil) { |job| job.perform }
      end
    end
    assert_equal SnowPlace.all.size, calls.size + detailed.size
    assert_equal SnowPlace.all.count(&:detailed?), detailed.size
    assert_includes detailed, [ 40.7128, -74.006 ] # NYC
  end
end
