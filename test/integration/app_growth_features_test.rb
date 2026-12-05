require "test_helper"
require "minitest/mock"

# Crews, pass filter, notification settings, storm tracker, Thursday push, tip jar and the Black Friday page.
class AppGrowthFeaturesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    resorts(:vail).update!(pass: "epic", other_passes: [])
    resorts(:breckenridge).update!(pass: "epic", other_passes: [ "indy" ])
    resorts(:alyeska).update!(pass: "ikon", other_passes: [])
  end

  test "pass filter keeps resorts on that pass" do
    assert resorts(:vail).on_pass?("epic")
    assert_not resorts(:vail).on_pass?("ikon")
    assert resorts(:breckenridge).on_pass?("indy")
    get "/api/app/powder?pass=ikon"
    assert_equal [ resorts(:alyeska).slug ], response.parsed_body["resorts"].map { |r| r["slug"] }
    get "/api/app/powder?lat=#{resorts(:vail).latitude}&lng=#{resorts(:vail).longitude}&miles=100"
    assert_not_includes response.parsed_body["resorts"].map { |r| r["slug"] }, resorts(:alyeska).slug
  end

  test "a crew is made, joined, and ranks resorts on everyone's passes" do
    post "/crew", params: { name: "Shredders", member_name: "Jo", pass: "epic" }
    crew = Crew.last
    assert_redirected_to "/crew/#{crew.token}?created=1"
    follow_redirect!
    assert_select "h1", "Shredders"
    assert_select "a[href^='sms:']"
    assert_select "form[action='/crew/#{crew.token}/join']", count: 0 # the creator is already in
    assert_select "meta[name=robots][content*=noindex]"

    other = open_session
    other.get "/crew/#{crew.token}"
    other.assert_select "form[action='/crew/#{crew.token}/join']"
    other.post "/crew/#{crew.token}/join", params: { member_name: "Sam", pass: "indy" }
    assert_equal 2, crew.members.count
    ids = crew.shared_resorts.map(&:id)
    assert_includes ids, resorts(:breckenridge).id # Epic and Indy
    assert_not_includes ids, resorts(:vail).id     # Epic only
  end

  test "settings page and API show this device's alerts, weekly and deals" do
    get "/notifications"
    assert_response :success
    sub = PushSubscription.create!(platform: "ios", endpoint: "c" * 64, p256dh: "", auth: "", resort: resorts(:vail))
    get "/push_subscriptions", params: { endpoint: sub.endpoint }
    assert_equal "Vail", response.parsed_body["alerts"].first["label"]
    patch "/push_subscriptions/settings", params: { endpoint: sub.endpoint, weekly: true }, as: :json
    assert response.parsed_body["weekly"]
    assert sub.reload.weekly
    assert_not sub.deals
  end

  test "storm tracker starts once for a big storm and ends when it passes" do
    sub = PushSubscription.create!(platform: "ios", endpoint: "d" * 64, p256dh: "", auth: "", resort: resorts(:vail))
    post "/push_subscriptions/live_start", params: { endpoint: sub.endpoint, start_token: "e" * 64 }, as: :json
    assert_response :no_content
    calls = []
    fake = ->(**kw) { calls << kw; Apns::Result.new(ok: true, gone: false) }
    Apns.stub(:enabled?, true) do
      Apns.stub(:live_activity, fake) do
        StormTracker.run({ resorts(:vail).id => 14.0 }, { resorts(:vail).id => 20.0 })
        StormTracker.run({ resorts(:vail).id => 14.0 }, { resorts(:vail).id => 20.0 }) # no second start
        assert_equal [ "start" ], calls.map { |c| c[:event] }
        post "/push_subscriptions/live_activity", params: { endpoint: sub.endpoint, slug: "vail", push_token: "f" * 64 }, as: :json
        assert_response :no_content
        StormTracker.run({ resorts(:vail).id => 0.5 }, { resorts(:vail).id => 1.0 })
      end
    end
    assert_equal %w[start end], calls.map { |c| c[:event] }
    assert_equal 14, calls.first[:state][:next3DaysIn]
    assert calls.first[:state].key?(:startsAt), "the Lock Screen countdown gets the storm's start"
    assert calls.first[:state].key?(:fallenIn)
    assert LiveActivity.last.ended_at
  end

  test "Thursday Powder Report goes to devices that opted in" do
    PushSubscription.create!(platform: "ios", endpoint: "a1" * 32, p256dh: "", auth: "", weekly: true)
    PushSubscription.create!(platform: "ios", endpoint: "b2" * 32, p256dh: "", auth: "")
    Apns.stub(:enabled?, true) do
      Resort.stub(:projected_totals, { resorts(:vail).id => 10.0 }) do
        assert_enqueued_jobs(1, only: PushDeliveryJob) { WeeklyReportJob.perform_now }
      end
    end
  end

  test "tip jar uses the original Stripe link until new links are set" do
    get "/about"
    assert_select "[data-tip-jar] a[data-tip=hot_chocolate][href='#{TipJar::ORIGINAL_LINK}']"
    assert_select "[data-tip-jar] a[data-tip=apres]", count: 0
    ENV["TIP_APRES_URL"] = "https://buy.stripe.com/test_x"
    ENV["TIP_APRES_PRICE"] = "$20"
    get "/about"
    assert_select "[data-tip-jar] a[data-tip=apres][href='https://buy.stripe.com/test_x']", text: /\$20/
  ensure
    ENV.delete("TIP_APRES_URL")
    ENV.delete("TIP_APRES_PRICE")
  end

  test "Black Friday page lists live deals and drops expired ones" do
    travel_to Date.new(2026, 11, 27) do
      get "/black-friday-ski-deals"
      assert_response :success
      assert_select "a[data-deal=evo]"
    end
    travel_to Date.new(2026, 11, 29) do
      get "/black-friday-ski-deals"
      assert_select "a[data-deal=evo]", count: 0
      assert_select "a[data-deal=christy-sports]"
    end
    travel_to Date.new(2026, 12, 10) do
      get "/black-friday-ski-deals"
      assert_select "a[data-deal]", count: 0
    end
  end

  test "the iPhone app gets the tab bar and no promo bar; the website is unchanged" do
    app = { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    get "/", headers: app
    assert_select "html.native-app"
    assert_select "meta[name=viewport][content*='viewport-fit=cover']"
    assert_select "nav.app-tabs a[data-tab]", 5
    assert_select "nav.app-tabs a[aria-current=page][data-tab=powder]"
    assert_select "aside[data-controller=promo]", count: 0

    get "/"
    assert_select "html.native-app", count: 0
    assert_select "nav.app-tabs", count: 0
    assert_select "aside[data-controller=promo]"
    assert_select "[data-controller=welcome]", count: 0 # first-launch welcome is app-only
    get "/", headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    assert_select "[data-controller=welcome] button[data-pass=epic]"
    assert_select "[data-controller=welcome]", text: /Siri/
    assert_select "[data-controller=welcome] [data-step=goal] button[data-goal]", 3 # powder, crew, home mountain
    assert_select "[data-controller=welcome] #welcome-resorts option[data-slug]"
  end

  test "the crew card shows for people not in a crew" do
    get "/"
    assert_select "aside[data-controller=crew-nudge] a[href=?]", new_crew_path
  end

  test "the Android app gets the app layout without iPhone-only features" do
    android = { "User-Agent" => "Mozilla/5.0 (Linux; Android 16; Pixel 9) AppleWebKit/537.36 Chrome/142.0 Mobile Safari/537.36 SnowWayApp/1.0 (Android)" }
    Apns.stub(:enabled?, true) do
      get "/", headers: android
      assert_select "html.native-app"
      assert_select "nav.app-tabs a[data-tab]", 5
      assert_select "[data-controller=welcome] button[data-pass=epic]"
      assert_select "[data-controller=welcome]", text: /Siri|Step 2 of 4/, count: 0
      assert_select "[data-controller=welcome]", text: /Step 1 of 3/ # pass, location, then goal (no notifications without Firebase keys)
      assert_select "[data-controller=welcome] [data-step=location] button[data-action='welcome#locate']"
      assert_select "meta[name=native-push]", count: 0 # Apple keys alone don't turn on Android notifications
      get "/notifications", headers: android
      assert_select "section.hidden h2", text: "Notifications on this device"
      assert_select "p", text: /Siri/, count: 0
      get "/", headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
      assert_select "meta[name=native-push][content=ios]"
    end
  end

  test "with Firebase keys the Android app offers notifications and gets them through FCM" do
    android = { "User-Agent" => "Mozilla/5.0 (Linux; Android 16) Chrome/142.0 Mobile Safari/537.36 SnowWayApp/1.0 (Android)" }
    token = "dQw4w9WgXcQ:APA91b" + "x" * 140
    Fcm.stub(:enabled?, true) do
      get "/", headers: android
      assert_select "meta[name=native-push][content=android]"
      assert_select "[data-controller=welcome]", text: /Step 1 of 4/ # pass, notifications, location, goal
      get "/notifications", headers: android
      assert_select "section.hidden h2", text: "Notifications on this device", count: 0

      post "/push_subscriptions", params: { platform: "android", resort_id: resorts(:vail).id, subscription: { endpoint: token } }, as: :json
      assert_response :created
      sub = PushSubscription.find_by!(endpoint: token)
      assert sub.android?

      sent = []
      Fcm.stub(:deliver, ->(**kw) { sent << kw; Fcm::Result.new(ok: true, gone: false) }) do
        assert sub.deliver(title: "Vail: 14\" in the next 3 days", body: "Tap for the forecast.", url: "/resorts/vail", tag: "powder-vail",
                           subtitle: "Powder alert · Colorado", level: "time-sensitive", image: "https://snowway.app/og/resorts/vail.png")
      end
      assert_equal token, sent.last[:token]
      assert_equal "time-sensitive", sent.last[:level]

      Fcm.stub(:deliver, ->(**) { Fcm::Result.new(ok: false, gone: true) }) { assert_not sub.deliver(title: "x", body: "y", url: "/", tag: "deal") }
      assert_not PushSubscription.exists?(endpoint: token) # uninstalled apps are forgotten
    end
  end

  test "FCM messages use Android channels, high priority for big storms, and the subtitle in the body" do
    request = nil
    response = Net::HTTPOK.new("1.1", "200", "OK")
    Fcm.stub(:post, ->(message) { request = message; response }) do
      result = Fcm.deliver(token: "t", title: "Vail: 20\"", body: "Also: Beaver Creek 18\"", url: "/resorts/vail", tag: "powder-vail",
                           subtitle: "Powder alert · Colorado", level: "time-sensitive", image: "https://snowway.app/og/resorts/vail.png", stay_url: "/resorts/vail/lodging",
                           category: "POWDER_ALERT", relevance: 0.8)
      assert result.ok
    end
    assert_equal "Powder alert · Colorado · Also: Beaver Creek 18\"", request[:notification][:body]
    assert_equal "HIGH", request[:android][:priority]
    assert_equal "powder", request[:android][:notification][:channel_id]
    assert_equal "https://snowway.app/og/resorts/vail.png", request[:android][:notification][:image]
    assert_equal({ url: "/resorts/vail", stay_url: "/resorts/vail/lodging" }, request[:data])

    Fcm.stub(:post, ->(message) { request = message; response }) { Fcm.deliver(token: "t", title: "Sale", body: "40% off", url: "/", tag: "deal", level: "passive") }
    assert_equal "deals", request[:android][:notification][:channel_id]
    assert_equal "NORMAL", request[:android][:priority]

    gone = Net::HTTPNotFound.new("1.1", "404", "Not Found")
    assert Fcm.gone?(gone)
    bad = Net::HTTPBadRequest.new("1.1", "400", "Bad Request")
    bad.instance_variable_set(:@body, { error: { details: [ { errorCode: "INVALID_ARGUMENT" } ] } }.to_json)
    bad.instance_variable_set(:@read, true)
    assert_not Fcm.gone?(bad) # a bad message must not wipe out good devices
  end

  test "the Crew tab lists every crew you're in, and the creator can rename one" do
    get "/crew"
    assert_redirected_to "/crew/new"
    post "/crew", params: { name: "Powder Hounds", member_name: "Sam", pass: "ikon" }
    post "/crew", params: { name: "Work friends", member_name: "Sam", pass: "ikon" }
    first, second = Crew.order(:id).last(2)
    get "/crew"
    assert_select "a[href='/crew/#{first.token}']", text: /Powder Hounds/
    assert_select "a[href='/crew/#{second.token}']", text: /Work friends/
    get "/crew/#{first.token}"
    assert_select "form[action='/crew/#{first.token}/rename']"
    post "/crew/#{first.token}/rename", params: { name: "Pow Hounds" }
    assert_equal "Pow Hounds", first.reload.name
    friend = open_session
    friend.post "/crew/#{first.token}/join", params: { member_name: "Maya", pass: "epic" }
    friend.get "/crew/#{first.token}"
    friend.assert_select "form[action='/crew/#{first.token}/rename']", count: 0 # only the creator
    friend.post "/crew/#{first.token}/rename", params: { name: "Hijacked" }
    assert_equal "Pow Hounds", first.reload.name
    post "/crew/#{second.token}/leave"
    get "/crew"
    assert_select "a[href='/crew/#{second.token}']", count: 0
  end

  test "joining again from another browser reuses your spot, and you can leave" do
    post "/crew", params: { name: "Red shred", member_name: "Justin", pass: "epic" }
    crew = Crew.last
    other = open_session
    other.get "/crew/#{crew.token}"
    other.assert_select "button[name=member_id]", text: "Justin"
    # Tapping your name links this browser to your spot.
    other.post "/crew/#{crew.token}/join", params: { member_id: crew.members.first.id }
    assert_equal 1, crew.members.count
    other.get "/crew/#{crew.token}"
    other.assert_select "li", text: /Justin.*\(you\)/
    # Typing a name already in the crew does the same.
    third = open_session
    third.post "/crew/#{crew.token}/join", params: { member_name: "justin", pass: "ikon" }
    assert_equal 1, crew.members.count
    assert_equal "ikon", crew.members.first.reload.pass
    # Leaving removes your spot.
    third.post "/crew/#{crew.token}/leave"
    assert_equal 0, crew.members.count
  end

  test "setting APP_STORE_ID turns on the Smart App Banner and the App Store button, each tagged with its campaign" do
    get "/app"
    assert_select "meta[name=apple-itunes-app]", count: 0
    assert_select "a[href^='https://apps.apple.com']", count: 0
    ENV["APP_STORE_ID"] = "6740000000"
    get "/app"
    assert_select "meta[name=apple-itunes-app][content='app-id=6740000000, affiliate-data=ct=web-banner&pt=#{AppLinks::PROVIDER_TOKEN}']"
    assert_select "a[href='https://apps.apple.com/app/apple-store/id6740000000?pt=#{AppLinks::PROVIDER_TOKEN}&ct=web-apppage&mt=8']", text: /App Store/
    assert_select "header[data-install-app-store-value*='ct=web-header']"
    get "/app", params: { utm_source: "email", utm_medium: "new_england", utm_campaign: "app-launch" }
    assert_select "a[data-placement=app_page_store][href*='ct=em-new-england']"
    get "/", headers: { "User-Agent" => "Mozilla/5.0 (iPhone) SnowWayApp/1.0 (iOS)" }
    assert_select "meta[name=apple-itunes-app]", count: 0 # not inside the app itself
  ensure
    ENV.delete("APP_STORE_ID")
  end
end
