require "test_helper"
require "minitest/mock"

class CrewAlertsTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @crew = Crew.create!(name: "Red Shred")
    @me = @crew.members.create!(member_token: "m", name: "Alex")
    PushSubscription.create!(endpoint: "https://push.example/c", p256dh: "k", auth: "a", crew: @crew)
  end

  def aged(days) = @crew.tap { |c| c.update_columns(created_at: days.days.ago) }

  test "a solo crew gets invite nudges on day 1, 3 and 7, then they stop" do
    sent = (0..12).filter_map { |d| CrewAlerts.nudge(aged(d))&.dig(:tag) }
    assert_equal %w[invite1 invite2 invite3], sent
  end

  test "an old crew gets one nudge, then no more" do
    assert_equal "Your crew is just you so far", CrewAlerts.nudge(aged(30))[:title]
    assert_nil CrewAlerts.nudge(aged(31))
    assert_nil CrewAlerts.nudge(aged(37))
  end

  test "a crew with a friend in it gets no invite nudge" do
    @crew.members.create!(member_token: "f", name: "Sam")
    assert_nil CrewAlerts.nudge(aged(1))
  end

  test "a solo crew with an upcoming trip is nudged about the trip" do
    trip = @crew.trips.create!(resort: resorts(:vail), starts_on: Date.current + 20, ends_on: Date.current + 22, created_by: @me)
    m = CrewAlerts.nudge(aged(1))
    assert_equal "Nobody's answered your Vail trip yet", m[:title]
    assert_equal "/trip/#{trip.token}", m[:path]
  end

  test "a storm at the crew's pick pushes once a week, with an ask that fits the crew's size" do
    @crew.define_singleton_method(:lead) { [ Resort.find_by(slug: "vail"), 14, 6 ] }
    m = CrewAlerts.storm(@crew)
    assert_equal "Vail is getting 14\" this week", m[:title]
    assert_match(/Send your crew the link/, m[:body])
    assert_nil CrewAlerts.storm(@crew) # once a week
    assert_nil CrewAlerts.storm(@crew, Date.current + 6)
    2.times { |i| @crew.members.create!(member_token: "x#{i}", name: "F#{i}") }
    @crew.members.reset
    big = CrewAlerts.storm(@crew, Date.current + 7)
    assert_equal "Who's in? Start a trip for it in one tap.", big[:body]
    assert_equal "/crew/#{@crew.token}#start-trip", big[:path]
  end

  test "run sends one push to the crew's phones and skips a day its trip already got an alert" do
    aged(1)
    PushSubscription.stub(:enabled?, true) do
      assert_enqueued_jobs(1, only: PushDeliveryJob) { CrewAlerts.run }
      @crew.trips.create!(resort: resorts(:vail), starts_on: Date.current + 20, ends_on: Date.current + 22, created_by: @me, last_alerted_on: Date.current)
      @crew.update_columns(invite_nudges_sent: 0, created_at: 3.days.ago)
      assert_no_enqueued_jobs(only: PushDeliveryJob) { CrewAlerts.run }
    end
  end
end
