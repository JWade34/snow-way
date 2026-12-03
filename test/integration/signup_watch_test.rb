require "test_helper"

class SignupWatchTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup do
    @cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    Rack::Attack.cache.store = Rails.cache
  end

  teardown do
    Rails.cache = @cache
    Rack::Attack.cache.store = @cache
  end

  test "Justin gets one email when bots pile up in an hour, and blocked bots are counted" do
    (SignupWatch::BLOCKED_ALERT_AT - 1).times { SignupWatch.blocked! }
    assert_enqueued_emails(1) { SignupWatch.blocked! }
    assert_no_enqueued_emails { SignupWatch.blocked! }
    assert_equal SignupWatch::BLOCKED_ALERT_AT + 1, SignupWatch.count("blocked")
  end

  test "a bot post through the form is counted and sent to PostHog as blocked, with no email address" do
    assert_enqueued_with(job: PosthogCaptureJob, args: [ "signup_blocked", "signup-bot", { "reason" => "no_key", "$process_person_profile" => false } ]) do
      post subscribers_path, params: { subscriber: { email: "stranger@snowfan.net" } }, headers: { "X-Forwarded-For" => "7.7.7.7" }
    end
    assert_equal 1, SignupWatch.count("blocked")
  end

  test "a real signup goes to PostHog server side under the visitor's own PostHog id" do
    cookies["ph_#{PosthogCaptureJob::KEY}_posthog"] = { distinct_id: "visitor-123" }.to_json
    post subscribers_path, params: { subscriber: { email: "real@snowfan.net", resort_id: resorts(:vail).id, key: Subscriber.form_key(10.seconds.ago) } },
         headers: { "Referer" => "https://snowway.app/resorts/vail" }
    job = enqueued_jobs.find { |j| j["job_class"] == "PosthogCaptureJob" }
    assert_equal [ "signup_saved", "visitor-123" ], job["arguments"].first(2)
    assert_equal "resort_alert", job["arguments"].last["form"]
    assert_not_includes job["arguments"].to_s, "real@snowfan.net"
  end

  test "welcome cap hit emails Justin once that hour" do
    Subscriber::WELCOMES_PER_HOUR.times { |i| Subscriber.create!(email: "w#{i}@snowfan.net", welcomed_at: Time.current) }
    key = Subscriber.form_key(10.seconds.ago)
    assert_enqueued_emails(1) { post subscribers_path, params: { subscriber: { email: "a1@snowfan.net", key: key } }, headers: { "X-Forwarded-For" => "8.8.8.1" } }
    assert_no_enqueued_emails { post subscribers_path, params: { subscriber: { email: "a2@snowfan.net", key: key } }, headers: { "X-Forwarded-For" => "8.8.8.2" } }
  end

  test "morning summary: skipped on a quiet day; lists signups, bots and a Resend warning otherwise" do
    assert_not SignupDigest.new.worth_sending?
    Subscriber.create!(email: "new@snowfan.net", page_path: "/resorts/vail")
    90.times { |i| Subscriber.create!(email: "old#{i}@snowfan.net", weekly_report: true, created_at: 3.days.ago) }
    3.times { SignupWatch.blocked! }
    digest = SignupDigest.new
    assert digest.worth_sending?
    mail = GrowthMailer.signup_digest(digest)
    assert_match "1 new, 3 bots blocked", mail.subject
    assert_match "/resorts/vail", mail.body.to_s
    assert_match "upgrade to Pro", mail.body.to_s
  end

  test "ten wrong admin passwords ban that IP for an hour, even with the right password after" do
    ENV["ADMIN_PASSWORD"] = "correct-horse-battery"
    wrong = ActionController::HttpAuthentication::Basic.encode_credentials("justin", "nope-nope-nope")
    right = ActionController::HttpAuthentication::Basic.encode_credentials("justin", "correct-horse-battery")
    10.times { get "/admin/subscribers", headers: { "Authorization" => wrong, "X-Forwarded-For" => "6.6.6.6" } }
    assert_response :unauthorized
    get "/admin/subscribers", headers: { "Authorization" => right, "X-Forwarded-For" => "6.6.6.6" }
    assert_response :forbidden
    get "/admin/subscribers", headers: { "Authorization" => right, "X-Forwarded-For" => "6.6.6.7" }
    assert_response :success
  ensure
    ENV.delete("ADMIN_PASSWORD")
  end
end
