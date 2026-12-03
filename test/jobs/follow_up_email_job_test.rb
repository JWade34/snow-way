require "test_helper"

class FollowUpEmailJobTest < ActiveJob::TestCase
  include ActionMailer::TestHelper

  test "resort signups get when-to-go and where-to-stay; everyone else gets this month's best places" do
    resort_sub = Subscriber.create!(email: "vail@snowfan.net", resort: resorts(:vail))
    mail = SubscriberMailer.follow_up(resort_sub)
    assert_equal "When to ski #{resorts(:vail).name}", mail.subject
    text = mail.text_part.body.to_s
    assert_match "Thanks so much for signing up for #{resorts(:vail).name} alerts!", text
    assert_match "/resorts/#{resorts(:vail).slug}/best-time-to-ski?utm_source=email", text
    assert_match "/resorts/#{resorts(:vail).slug}/where-to-stay", text
    assert_match "snowway.app/crew?", text
    assert_no_match "—", text + mail.html_part.body.to_s

    travel_to Date.new(2027, 1, 12) do
      mail = SubscriberMailer.follow_up(Subscriber.create!(email: "any@snowfan.net"))
      assert_equal "Where to ski this month", mail.subject
      assert_match "best-places-to-ski-in-january", mail.text_part.body.to_s
      assert_match "List-Unsubscribe=One-Click", mail.header["List-Unsubscribe-Post"].to_s
    end
  end

  test "sends once per address 3+ days after signup, skips Wed/Thu, unsubscribed people and earlier signups" do
    travel_to Time.utc(2026, 12, 4, 17) do
      Subscriber.create!(email: "two@snowfan.net")
      Subscriber.create!(email: "two@snowfan.net", resort: resorts(:vail))
      Subscriber.create!(email: "gone@snowfan.net", unsubscribed_at: Time.current)
    end
    Subscriber.create!(email: "early@snowfan.net", created_at: Time.utc(2026, 12, 1))

    travel_to Time.utc(2026, 12, 6, 17) do # Sunday, only 2 days later
      assert_emails(0) { perform_enqueued_jobs { FollowUpEmailJob.perform_now } }
    end
    travel_to Time.utc(2026, 12, 9, 17) do # Wednesday
      assert_emails(0) { perform_enqueued_jobs { FollowUpEmailJob.perform_now } }
    end
    travel_to Time.utc(2026, 12, 11, 17) do # Friday
      assert_emails(1) { perform_enqueued_jobs { FollowUpEmailJob.perform_now } }
      assert_equal "When to ski #{resorts(:vail).name}", ActionMailer::Base.deliveries.last.subject
      assert_emails(0) { perform_enqueued_jobs { FollowUpEmailJob.perform_now } }
    end
  end
end
