require "test_helper"

class WeeklyReportJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  test "sends once per email to opted-in subscribers only, then waits a week" do
    Subscriber.create!(email: "weekly@example.com", resort: resorts(:vail), weekly_report: true)
    Subscriber.create!(email: "weekly@example.com", resort: resorts(:breckenridge), weekly_report: true)
    Subscriber.create!(email: "alerts-only@example.com", resort: resorts(:vail))
    Subscriber.create!(email: "gone@example.com", weekly_report: true, unsubscribed_at: Time.current)
    assert_enqueued_emails 1 do
      WeeklyReportJob.perform_now
    end
    assert_no_enqueued_emails { WeeklyReportJob.perform_now }
  end

  test "launch week leads with the app note and the launch subject; reminder after; gone after Christmas Eve" do
    ENV["APP_STORE_ID"] = "6840412790"
    sub = Subscriber.create!(email: "launch@example.com", resort: resorts(:vail), weekly_report: true)
    ranked = [ [ resorts(:vail), 12.0 ] ]
    travel_to Date.new(2026, 12, 3) do
      mail = SubscriberMailer.weekly_report(sub, ranked)
      assert_match "The SnowWay app is out", mail.subject
      assert_match "Red River and Taos", mail.text_part.body.to_s
      assert_match "utm_campaign=app-launch", mail.html_part.body.to_s
    end
    travel_to Date.new(2026, 12, 17) do
      mail = SubscriberMailer.weekly_report(sub, ranked)
      assert_no_match "app is out", mail.subject
      assert_no_match "Red River", mail.text_part.body.to_s
      assert_match "free on the App Store", mail.text_part.body.to_s
    end
    travel_to Date.new(2026, 12, 31) do
      assert_no_match "SnowWay iPhone app", SubscriberMailer.weekly_report(sub, ranked).text_part.body.to_s
    end
  ensure
    ENV.delete("APP_STORE_ID")
  end
end
