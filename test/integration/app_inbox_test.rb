require "test_helper"
require "minitest/mock"

class AppInboxTest < ActionDispatch::IntegrationTest
  APP_UA = "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)"
  TOKEN = "a" * 64

  test "a delivered app notification is logged with an in-app link, and the inbox lists and clears it" do
    sub = PushSubscription.create!(endpoint: TOKEN, platform: "ios", p256dh: "", auth: "")
    Apns.stub(:enabled?, true) do
      Apns.stub(:deliver, ->(**) { Apns::Result.new(ok: true, gone: false) }) do
        assert sub.deliver(title: "Brighton: 14\" coming", body: "Biggest storm of the week", url: "https://snowway.app/resorts/brighton?utm_source=push", tag: "powder")
      end
    end
    n = AppNotification.last
    assert_equal "/resorts/brighton", n.url # iPhone links drop utm tags (the app logs taps itself)

    post app_notifications_path, params: { endpoint: TOKEN }, as: :json
    data = JSON.parse(response.body)
    assert_equal 1, data["unseen"]
    assert_equal "Brighton: 14\" coming", data["items"].first["title"]

    post seen_app_notifications_path, params: { endpoint: TOKEN, ids: [ n.id ] }, as: :json
    assert_response :no_content
    post app_notifications_path, params: { endpoint: TOKEN }, as: :json
    assert_equal 0, JSON.parse(response.body)["unseen"]
  end

  test "clearing removes one alert or all of them, only for that phone" do
    a = AppNotification.create!(endpoint: TOKEN, title: "one")
    AppNotification.create!(endpoint: TOKEN, title: "two")
    other = AppNotification.create!(endpoint: "b" * 64, title: "someone else's")
    post clear_app_notifications_path, params: { endpoint: TOKEN, ids: [ a.id, other.id ] }, as: :json
    assert_response :no_content
    assert_equal [ "two" ], AppNotification.where(endpoint: TOKEN).pluck(:title)
    assert AppNotification.exists?(other.id)
    post clear_app_notifications_path, params: { endpoint: TOKEN }, as: :json
    assert_equal 0, AppNotification.where(endpoint: TOKEN).count
    assert AppNotification.exists?(other.id)
  end

  test "failed pushes aren't logged, and unknown or junk tokens get an empty inbox" do
    sub = PushSubscription.create!(endpoint: TOKEN, platform: "ios", p256dh: "", auth: "")
    Apns.stub(:enabled?, true) do
      Apns.stub(:deliver, ->(**) { Apns::Result.new(ok: false, gone: false) }) do
        sub.deliver(title: "x", body: "y", url: "/", tag: "powder")
      end
    end
    assert_equal 0, AppNotification.count
    post app_notifications_path, params: { endpoint: "<script>" }, as: :json
    assert_equal({ "unseen" => 0, "items" => [] }, JSON.parse(response.body))
  end

  test "links off snowway.app are dropped and old notifications are pruned" do
    assert_nil AppNotification.in_app_path("https://evil.example/x")
    AppNotification.create!(endpoint: TOKEN, title: "old", created_at: 40.days.ago)
    AppNotification.record(endpoint: TOKEN, title: "new", body: nil, url: "/", tag: "weekly")
    assert_equal [ "new" ], AppNotification.where(endpoint: TOKEN).pluck(:title)
  end

  test "the app has the inbox bar, the Alerts tab dot and the Recent alerts list; the website has none" do
    get notification_settings_path, headers: { "User-Agent" => APP_UA }
    assert_select "[data-controller=app-inbox] [data-app-inbox-target=banner][hidden]"
    assert_select "a[data-tab=alerts] [data-inbox-dot][hidden]"
    assert_select "#recent-alerts[hidden]"
    get notification_settings_path
    assert_select "[data-controller=app-inbox]", 0
    assert_select "#recent-alerts", 0
  end
end
