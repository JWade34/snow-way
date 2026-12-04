require "test_helper"

class ForecasterTakeTest < ActiveSupport::TestCase
  def take(**attrs)
    ForecasterTake.create!({ forecaster_name: "Seth Linden", outlet_name: "Seth's Weather Reports", url: "https://sethsweather.com/",
                             body: "Two waves this weekend. Favor the northern mountains Saturday.", region: "colorado",
                             posted_on: Date.current, published: true }.merge(attrs))
  end

  test "a regional take covers resorts in that region and shows for ten days" do
    t = take
    assert_equal t, ForecasterTake.for_resort(resorts(:vail))
    assert_equal t, ForecasterTake.for_region("colorado")
    assert_nil ForecasterTake.for_region("utah")
    t.update!(posted_on: Date.current - 11)
    assert_nil ForecasterTake.for_resort(resorts(:vail))
  end

  test "resort slugs cover places outside the five regions; hidden takes never show" do
    t = take(region: "", resort_slugs: "vail, breckenridge")
    assert t.covers?(resorts(:vail))
    t.update!(published: false)
    assert_nil ForecasterTake.for_resort(resorts(:vail))
  end

  test "needs a place and a real link" do
    refute ForecasterTake.new(forecaster_name: "X", url: "sethsweather.com", body: "Hi", posted_on: Date.current).valid?
    bad = ForecasterTake.new(forecaster_name: "X", url: "https://x.com", body: "Hi", posted_on: Date.current)
    refute bad.valid?
    assert_includes bad.errors.full_messages.join, "Pick a region"
  end
end
