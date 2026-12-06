require "test_helper"
require "minitest/mock"

# The 5 AM overnight alert: fires at 5 AM at the resort, once a morning, only after a real powder night.
class OvernightAlertJobTest < ActiveJob::TestCase
  setup do
    @vail = resorts(:vail)
    # Denver is UTC-7 in December: 5 AM local is 12:00 UTC.
    @five_am = Time.utc(2026, 12, 10, 12, 0)
    hours = (-12..30).map do |i|
      at = @five_am + i.hours
      local = at - 7.hours
      { "t" => local.strftime("%Y-%m-%dT%H:00"), "at" => at.to_i, "snow_in" => i.negative? ? 0.6 : 0.1 }
    end
    @vail.update_columns(hourly_forecast: hours)
    @sub = PushSubscription.create!(platform: "ios", endpoint: "e" * 64, p256dh: "", auth: "", resort: @vail, overnight: true)
  end

  test "the resort's clock and its stored hours give the overnight total" do
    assert_equal 5, @vail.local_now(@five_am).hour
    assert_equal 7.2, @vail.overnight_snow(@five_am) # 12 past hours at 0.6 inches
    assert_equal 10, @vail.upcoming_hours(10, @five_am).size
    assert @vail.upcoming_hours(72, @five_am).all? { |h| h["at"] >= @five_am.to_i - 3600 }, "the website never shows past hours"
  end

  test "sends at 5 AM local, once a morning" do
    PushSubscription.stub(:enabled?, true) do
      assert_enqueued_jobs(1, only: PushDeliveryJob) { OvernightAlertJob.perform_now(@five_am) }
      assert_equal Date.new(2026, 12, 10), @sub.reload.last_overnight_on
      assert_no_enqueued_jobs(only: PushDeliveryJob) { OvernightAlertJob.perform_now(@five_am + 10.minutes) }
      assert_no_enqueued_jobs(only: PushDeliveryJob) { OvernightAlertJob.perform_now(@five_am + 1.hour) } # 6 AM
    end
  end

  test "not for a light night or for phones that didn't ask" do
    @vail.update_columns(hourly_forecast: @vail.hourly_forecast.map { |h| h.merge("snow_in" => 0.1) })
    other = PushSubscription.create!(platform: "ios", endpoint: "f" * 64, p256dh: "", auth: "", resort: @vail)
    PushSubscription.stub(:enabled?, true) do
      assert_no_enqueued_jobs(only: PushDeliveryJob) { OvernightAlertJob.perform_now(@five_am) }
    end
    assert_not other.overnight
  end

  test "the message names the resort and the inches" do
    m = OvernightAlertJob.message(@vail, 7.2)
    assert_equal "Vail: 7\" overnight", m[:title]
    assert_match "/resorts/vail", m[:url]
  end
end
