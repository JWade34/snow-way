require "test_helper"

class WeeklyReportJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  test "sends once per email to opted-in subscribers only, then waits a week" do
    Subscriber.create!(email: "weekly@example.com", resort: resorts(:vail), weekly_report: true)
    Subscriber.create!(email: "weekly@example.com", resort: resorts(:breckenridge), weekly_report: true)
    Subscriber.create!(email: "alerts-only@example.com", resort: resorts(:vail))
    Subscriber.create!(email: "gone@example.com", weekly_report: true, unsubscribed_at: Time.current)
    assert_emails 1 do
      perform_enqueued_jobs { WeeklyReportJob.perform_now }
    end
    assert_emails(0) { perform_enqueued_jobs { WeeklyReportJob.perform_now } }
  end

  class RefusedDelivery
    def initialize(*) = nil
    def deliver!(_mail) = raise(Net::ReadTimeout)
  end

  test "a send the email provider refuses stays unmarked, and the catch-up run sends it without a second push" do
    sub = Subscriber.create!(email: "retry@example.com", resort: resorts(:vail), weekly_report: true)
    ActionMailer::Base.add_delivery_method :refused, RefusedDelivery
    SubscriberMailer.delivery_method = :refused
    assert_performed_jobs(6, only: SubscriberEmailJob) { perform_enqueued_jobs { WeeklyReportJob.perform_now } } # 1 try + 5 retries
    assert_nil sub.reload.weekly_sent_at
    SubscriberMailer.delivery_method = :test
    assert_emails(1) { perform_enqueued_jobs { WeeklyReportJob.perform_now(true) } }
    assert sub.reload.weekly_sent_at
  ensure
    SubscriberMailer.delivery_method = :test
  end

  test "catch-up run sends to anyone not yet marked" do
    sub = Subscriber.create!(email: "late@example.com", resort: resorts(:vail), weekly_report: true)
    assert_emails 1 do
      perform_enqueued_jobs { WeeklyReportJob.perform_now(true) }
    end
    assert sub.reload.weekly_sent_at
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
