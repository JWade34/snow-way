require "test_helper"

class EmailTrackingTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  SECRET = "whsec_" + Base64.strict_encode64("test-signing-secret-1234567890ab")

  def signed_post(body)
    id, stamp = "msg_1", Time.current.to_i.to_s
    sig = Base64.strict_encode64(OpenSSL::HMAC.digest("SHA256", Base64.decode64(SECRET.delete_prefix("whsec_")), "#{id}.#{stamp}.#{body}"))
    post "/webhooks/resend", params: body, headers: { "Content-Type" => "application/json", "svix-id" => id, "svix-timestamp" => stamp, "svix-signature" => "v1,#{sig}" }
  end

  test "analytics id is stable per address, case-insensitive, and never contains the address" do
    id = AnalyticsId.for("Sam@Example.com")
    assert_equal id, AnalyticsId.for(" sam@example.com ")
    assert_match(/\Asw-[0-9a-f]{24}\z/, id)
    assert_not_includes id, "sam"
  end

  test "resend webhook needs a valid signature, then records the event for our subscriber and sends it to PostHog by analytics id" do
    ENV["RESEND_WEBHOOK_SECRET"] = SECRET
    sub = Subscriber.create!(email: "reader@example.com")
    body = { type: "email.opened", created_at: Time.current.iso8601, data: { email_id: "e_1", to: [ "Reader@example.com" ], subject: "Powder alert: Alta forecast 14\" in the next 3 days" } }.to_json

    post "/webhooks/resend", params: body, headers: { "Content-Type" => "application/json" }
    assert_response :unauthorized

    assert_enqueued_with(job: PosthogCaptureJob, args: [ "email_opened", AnalyticsId.for("reader@example.com"), { "email_kind" => "powder_alert", "email_id" => "e_1" } ]) { signed_post(body) }
    assert_response :ok
    ev = EmailEvent.last
    assert_equal [ "opened", "powder_alert", sub.id ], [ ev.event, ev.kind, ev.subscriber_id ]

    stranger = { type: "email.delivered", data: { email_id: "e_2", to: [ "someone-else@example.com" ], subject: "x" } }.to_json
    assert_no_difference("EmailEvent.count") { signed_post(stranger) }
  ensure
    ENV.delete("RESEND_WEBHOOK_SECRET")
  end

  test "a crew member can add an email after joining, gets one trip reminder, and can unsubscribe" do
    post "/crew", params: { name: "Email Crew", member_name: "Sam", pass: "epic" }
    crew = Crew.order(:created_at).last
    post "/crew/#{crew.token}/email", params: { email: "sam@snowmail.co" }
    me = crew.members.first.reload
    assert_equal "sam@snowmail.co", me.email
    assert me.emailable?
    follow_redirect!
    assert_includes response.body, "Trip updates are on"
    assert_includes response.body, AnalyticsId.for("sam@snowmail.co")

    trip = Trip.create!(crew: crew, resort: resorts(:vail), starts_on: Date.current + 3, ends_on: Date.current + 5, created_by: me)
    assert_enqueued_emails(1) { TripReminderJob.perform_now }
    assert trip.reload.reminder_sent_at
    assert_no_enqueued_emails { TripReminderJob.perform_now }

    mail = CrewMailer.trip_soon(me, trip)
    assert_equal "Getting ready for your trip to Vail", mail.subject
    assert_includes mail.text_part.body.to_s, "/crew-emails/#{me.email_token}/unsubscribe"
    post "/crew-emails/#{me.email_token}/unsubscribe"
    assert_not me.reload.emailable?
  end
end
