require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  PASSWORD = "test-admin-password-123"

  setup do
    @previous = ENV["ADMIN_PASSWORD"]
    ENV["ADMIN_PASSWORD"] = PASSWORD
    @auth = { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("justin", PASSWORD) }
    @vail = resorts(:vail)
  end

  teardown { ENV["ADMIN_PASSWORD"] = @previous }

  test "admin is hidden without a password configured and locked without credentials" do
    ENV["ADMIN_PASSWORD"] = ""
    get "/admin"
    assert_response :not_found

    ENV["ADMIN_PASSWORD"] = PASSWORD
    get "/admin"
    assert_redirected_to "/admin/login"
    get "/admin.json"
    assert_response :unauthorized
    get "/admin", headers: { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("justin", "wrong") }
    assert_response :unauthorized

    %w[/admin /admin/resorts /admin/import /admin/gear /admin/gear/new /admin/subscribers /admin/subscribers.csv].each do |path|
      get path, headers: @auth
      assert_response :success, path
      assert_equal "noindex, nofollow", response.headers["X-Robots-Tag"], path
    end
  end

  test "the sign-in form logs in, returns to the page asked for, and logs out" do
    get "/admin/subscribers"
    assert_redirected_to "/admin/login"
    get "/admin/login"
    assert_response :success
    post "/admin/login", params: { password: "wrong-password-here" }
    assert_response :unauthorized
    post "/admin/login", params: { password: PASSWORD }
    assert_redirected_to "/admin/subscribers"
    get "/admin/subscribers"
    assert_response :success
    ENV["ADMIN_PASSWORD"] = "a-new-admin-password-456"
    get "/admin/subscribers"
    assert_redirected_to "/admin/login", "changing the password signs browsers out"
    ENV["ADMIN_PASSWORD"] = PASSWORD
    get "/admin/subscribers"
    assert_response :success
    delete "/admin/logout"
    get "/admin/subscribers"
    assert_redirected_to "/admin/login"
  end

  test "pasted notes mark resorts ridden and save draft takes and tips" do
    post "/admin/import", headers: @auth, params: { text: "Vail and Breck\nVail: back bowls on a powder day.\n- ride Blue Sky Basin early\nNowhere Peak: great" }
    assert_response :success
    visit = @vail.reload.visit
    assert_equal "back bowls on a powder day.", visit.take
    assert_equal [ "ride Blue Sky Basin early" ], visit.tips_list
    assert_not visit.published?
    assert_includes response.body, "Nowhere Peak"
    assert_nil LocalTake.for_resort("vail"), "drafts stay private"
  end

  test "published takes show on the resort page and the author page" do
    @vail.create_visit!(take: "Go to the back bowls.", tips: "Blue Sky early", published: true)
    get "/resorts/vail"
    assert_includes response.body, "Go to the back bowls."
    assert_includes response.body, "Local&#39;s take on Vail"
    get "/authors/justin-mckelvey"
    assert_includes response.body, "Resorts Justin has ridden"
  end

  test "unchecking a resort keeps a visit that has a take" do
    @vail.create_visit!(take: "Keep me")
    patch "/admin/resorts", headers: @auth, params: { resort_ids: [] }
    assert ResortVisit.exists?(resort: @vail)
  end

  test "what-i-ride lists only public gear and 404s when nothing is public" do
    GearItem.create!(category: "Snowboards", brand: "Burton", model: "Secret Board", notes: "paid $200")
    get "/what-i-ride"
    assert_response :not_found

    GearItem.create!(category: "Boots", brand: "Vans", model: "Infuse", public: true, public_note: "Comfy all day")
    get "/what-i-ride"
    assert_response :success
    assert_includes response.body, "Vans Infuse"
    assert_not_includes response.body, "Secret Board"
    assert_not_includes response.body, "paid $200"
    assert_includes SitePages.all_paths, "/what-i-ride"
  end

  test "growth shows the email list, the app path and a sync button; App Store taps are counted" do
    post "/t/app", params: { page: "/app" }
    post "/t/app", params: { page: "nope" }
    assert_equal 1, AppStoreClick.count
    ENV["ASC_KEY_ID"], ENV["ASC_ISSUER_ID"], ENV["ASC_PRIVATE_KEY"] = "k", "i", "p"
    get "/admin/growth", headers: @auth
    assert_response :success
    assert_includes response.body, "Email list"
    assert_includes response.body, "Path into the app"
    assert_includes response.body, "Email health"
    assert_includes response.body, "Indexing (automatic, daily)"
    assert_includes response.body, "Crews and app engagement"
    assert_includes response.body, "Sync now"
    assert_enqueued_with(job: AppStoreSyncJob) { post "/admin/growth/app_store_sync", headers: @auth }
    assert_redirected_to "/admin/growth"
    ENV["PLAY_REPORTS_BUCKET"], ENV["PLAY_SERVICE_ACCOUNT_JSON"] = "gs://pubsite_prod_rev_123", "{}"
    get "/admin/growth", headers: @auth
    assert_includes response.body, "Android app (Google Play)"
    assert_enqueued_with(job: PlayStoreSyncJob) { post "/admin/growth/play_store_sync", headers: @auth }
  ensure
    %w[ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY PLAY_REPORTS_BUCKET PLAY_SERVICE_ACCOUNT_JSON].each { |k| ENV.delete(k) }
  end

  test "crews page lists every crew with its members, and new members record where they joined" do
    post "/crew", params: { name: "Test Crew", member_name: "Sam", pass: "ikon" }, headers: { "User-Agent" => "Mozilla/5.0 SnowWayApp/1.0 (iOS)" }
    crew = Crew.order(:created_at).last
    assert_equal "iPhone app", crew.members.first.platform
    get "/admin/crews", headers: @auth
    assert_response :success
    assert_includes response.body, crew.name
    assert_includes response.body, "iPhone app"
  end

  test "a forecaster take saved in admin shows on the resort page and regional weekend page" do
    get "/admin/forecasters/new", headers: @auth
    assert_response :success
    post "/admin/forecasters", headers: @auth, params: { forecaster_take: { forecaster_name: "Seth Linden", outlet_name: "Seth's Weather Reports",
      url: "https://sethsweather.com/", body: "Favor the northern mountains Saturday.", region: "colorado", posted_on: Date.current.iso8601, published: "1" } }
    assert_redirected_to "/admin/forecasters"
    get "/resorts/vail"
    assert_select "#forecaster-take-heading", "Seth Linden on Vail"
    assert_select %(a[data-forecaster="Seth's Weather Reports"][href="https://sethsweather.com/"])
    get "/colorado-ski-forecast-this-weekend"
    assert_select "#forecaster-take-heading", /Seth Linden on Colorado/
    get "/utah-ski-forecast-this-weekend"
    assert_select "#forecaster-take-heading", false
    get "/ski-resorts/colorado"
    assert_select "#forecaster-take-heading", /Seth Linden on Colorado/
    assert_match "What is the Colorado snow forecast for the next 7 days?", response.body
  end
end
