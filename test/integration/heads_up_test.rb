require "test_helper"

class HeadsUpTest < ActionDispatch::IntegrationTest
  setup do
    ENV["ADMIN_PASSWORD"] = "test-password-123456"
    @auth = { "Authorization" => ActionController::HttpAuthentication::Basic.encode_credentials("justin", "test-password-123456") }
    Rails.cache.clear
  end

  test "heads-up goes once to people who signed up before the consent change, only after typing send" do
    old = Subscriber.create!(email: "early@example.com", created_at: HeadsUpEmail::CUTOFF - 2.days)
    Subscriber.create!(email: "new@example.com", created_at: HeadsUpEmail::CUTOFF + 1.hour)
    assert_includes HeadsUpEmail.pending.map(&:email), "early@example.com"
    assert_not_includes HeadsUpEmail.pending.map(&:email), "new@example.com"

    get "/admin/subscribers", headers: @auth
    assert_includes response.body, "One small change to SnowWay emails"

    assert_no_enqueued_emails { post "/admin/subscribers/heads_up", headers: @auth }
    sent = HeadsUpEmail.pending.size
    assert_enqueued_emails(sent) { post "/admin/subscribers/heads_up", params: { confirm: "send" }, headers: @auth }
    assert_empty HeadsUpEmail.pending
    assert_no_enqueued_emails { post "/admin/subscribers/heads_up", params: { confirm: "send" }, headers: @auth }
    assert old.persisted?
  end
end
