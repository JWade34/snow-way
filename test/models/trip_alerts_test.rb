require "test_helper"

class TripAlertsTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @crew = Crew.create!(name: "Red Shred")
    @host = @crew.members.create!(member_token: "h", name: "Justin")
    @jay = @crew.members.create!(member_token: "j", name: "Jay")
    @trip = @crew.trips.create!(resort: resorts(:vail), starts_on: Date.current + 3, ends_on: Date.current + 5, created_by: @host)
    @trip.rsvps.create!(crew_member: @host, status: "in")
    @sub = PushSubscription.create!(endpoint: "https://push.example/1", p256dh: "k", auth: "a", crew: @crew)
  end

  test "a friend joining tells the crew, at most every 2 hours" do
    @trip.rsvps.create!(crew_member: @jay, status: "in")
    assert_enqueued_with(job: PushDeliveryJob) { TripAlerts.friend_joined(@trip.reload, @jay) }
    assert_no_enqueued_jobs { TripAlerts.friend_joined(@trip.reload, @jay) }
  end

  test "the first daily pass inside the forecast window says the live forecast is on, then stays quiet until it moves 3 inches" do
    assert_enqueued_jobs(1) { TripAlerts.daily(@trip, Date.current) }
    assert_equal Date.current, @trip.reload.last_alerted_on
    assert_no_enqueued_jobs { TripAlerts.daily(@trip, Date.current) } # once a day
    @trip.update_columns(last_alerted_on: nil, forecast_alert_inches: @trip.forecast_inches)
    assert_nil TripAlerts.daily_message(@trip) # no change, not 7 days out
    @trip.update_columns(forecast_alert_inches: @trip.forecast_inches + 5)
    assert_match(/went down/, TripAlerts.daily_message(@trip)[:title])
  end

  test "7 days out gets a countdown nudge" do
    week = @crew.trips.create!(resort: resorts(:vail), starts_on: Date.current + 7, ends_on: Date.current + 9)
    week.update_column(:forecast_alert_inches, week.forecast_inches)
    assert_equal "7 days to Vail", TripAlerts.daily_message(week)[:title]
  end

  test "trips that are over get nothing" do
    @trip.update_columns(starts_on: Date.current - 5, ends_on: Date.current - 3)
    assert_no_enqueued_jobs { TripAlerts.daily(@trip) }
  end

  test "the invite says who's asking, the snow hook and the ask" do
    text = @trip.invite_text
    assert text.start_with?("Justin wants to ski Vail, #{@trip.dates_label}.")
    assert text.end_with?("You in?")
    @trip.rsvps.create!(crew_member: @jay, status: "in")
    assert_includes @trip.reload.invite_text, "Jay is in too."
    @host.update!(name: nil)
    assert @trip.reload.invite_text.start_with?("Ski trip: Vail")
  end
end

