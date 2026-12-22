require "test_helper"

class SitePagesTest < ActionDispatch::IntegrationTest
  test "every indexable page renders with one h1, a title, and valid JSON-LD" do
    SitePages.all_paths.each do |path|
      get path
      assert_response :success, "#{path} failed"
      assert_select "h1", { count: 1 }, "#{path} needs exactly one h1"
      assert_select "title"
      css_select('script[type="application/ld+json"]').each { |s| JSON.parse(s.text) }
    end
  end

  test "sitemap-all lists every indexable page (Bing; Google gets only the core)" do
    get "/sitemap-all.xml"
    SitePages.all_paths.each { |path| assert_includes response.body, "<loc>#{SitePages.url(path)}</loc>" }
  end

  test "snow forecast map carries every mapped resort and loads Leaflet only there" do
    get "/snow-forecast-map"
    assert_response :success
    points = JSON.parse(css_select("[data-snow-map-points-value]").first["data-snow-map-points-value"])
    assert_equal Resort.where.not(latitude: nil).where.not(longitude: nil).count, points.size
    assert points.all? { |p| p.key?("a") && p.key?("o") && p.key?("i") && p["s"].present? }
    assert_select "link[href*=leaflet]"
    assert_select "a[href='/snow-forecast-map']" # footer link
    get "/where-is-it-snowing"
    assert_select "link[href*=leaflet]", count: 0
    assert_select "a[href='/snow-forecast-map']"
  end

  test "New England snow study renders from NOAA station data and is linked" do
    get "/when-does-it-snow-in-new-england"
    assert_response :success
    assert_select "h1", "When does it snow in New England?"
    assert_includes response.body, "January and February, almost equally"
    assert_select "table tbody tr", minimum: 7
    get "/new-england"
    assert_select "a[href='/when-does-it-snow-in-new-england']"
    get "/llms.txt"
    assert_includes response.body, "/when-does-it-snow-in-new-england"
  end

  test "IndexNow key file is served" do
    get "/#{IndexNow::KEY}.txt"
    assert_response :success
    assert_equal IndexNow::KEY, response.body
  end

  test "embed allows framing and is noindex" do
    get "/embed/powder-rankings"
    assert_response :success
    assert_nil response.headers["X-Frame-Options"]
    assert_select "meta[name=robots][content=noindex]"
  end

  test "resort share image is a PNG" do
    get "/og/resorts/vail.png"
    assert_response :success
    assert_equal "image/png", response.media_type
    assert response.body.start_with?("\x89PNG".b)
  end

  test "city hub pages list nearby resorts by distance" do
    Resort.sync_from_data_file!
    get "/ski-resorts-near/denver"
    assert_response :success
    assert_select "h1", "Ski resorts near Denver"
    assert_select "table tbody tr", minimum: 3
  end

  test "region page answers which resort has the most snow" do
    get "/ski-resorts/colorado"
    assert_select "section", /Breckenridge leads Colorado with 9.0"/
  end

  test "unknown region, hub, and guide return 404" do
    %w[/ski-resorts/narnia /ski-resorts-near/atlantis /guides/nope].each do |path|
      get path
      assert_response :not_found, path
    end
  end

  test "powder alert signup stores a subscriber once per email and resort" do
    assert_difference "Subscriber.count", 1 do
      post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: " Skier@Snowfan.net ", resort_id: resorts(:vail).id, threshold_inches: 12 } }, as: :turbo_stream
    end
    assert_response :success
    assert_equal "skier@snowfan.net", Subscriber.last.email
    assert_no_difference "Subscriber.count" do
      post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "skier@snowfan.net", resort_id: resorts(:vail).id } }, as: :turbo_stream
    end
  end

  test "invalid email is rejected" do
    assert_no_difference "Subscriber.count" do
      post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "not-an-email" } }, as: :turbo_stream
    end
  end

  test "powder report snapshots are archived and listed" do
    report = PowderReport.snapshot!
    get "/powder-report/#{report.week_of.iso8601}"
    assert_response :success
    assert_select "h1", /Breckenridge leads North America/
    get "/powder-report"
    assert_select "a[href=?]", "/powder-report/#{report.week_of.iso8601}"
  end

  test "powder calendar signup returns a working PDF download" do
    post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "cal@snowfan.net", magnet: "powder-calendar" } }, as: :turbo_stream
    subscriber = Subscriber.find_by!(email: "cal@snowfan.net")
    assert_equal "powder-calendar", subscriber.source
    assert_includes response.body, powder_calendar_download_path(subscriber.token)
    get powder_calendar_download_path(subscriber.token)
    assert_response :success
    assert_equal "application/pdf", response.media_type
    assert response.body.start_with?("%PDF")
  end

  test "calendar download requires a valid token" do
    get powder_calendar_download_path("nope")
    assert_response :not_found
  end

  test "packing checklist signup returns a PDF" do
    post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "pack@snowfan.net", magnet: "packing-checklist" } }, as: :turbo_stream
    subscriber = Subscriber.find_by!(email: "pack@snowfan.net")
    assert_includes response.body, lead_magnet_download_path("packing-checklist", subscriber.token)
    get lead_magnet_download_path("packing-checklist", subscriber.token)
    assert_equal "application/pdf", response.media_type
    get lead_magnet_download_path("nope", subscriber.token)
    assert_response :not_found
  end

  test "trip planner signup returns a PDF" do
    post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "plan@snowfan.net", magnet: "ski-trip-planner" } }, as: :turbo_stream
    subscriber = Subscriber.find_by!(email: "plan@snowfan.net")
    assert_includes response.body, "ski-trip-planner-form"
    get lead_magnet_download_path("ski-trip-planner", subscriber.token)
    assert_equal "application/pdf", response.media_type
  end

  test "new signups get the weekly report and can turn it off and on with their link" do
    post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "weekly-toggle@snowfan.net" } }
    subscriber = Subscriber.find_by!(email: "weekly-toggle@snowfan.net")
    assert subscriber.weekly_report
    get weekly_report_path(subscriber.token)
    assert_response :success
    assert subscriber.reload.weekly_report, "GET must not change anything"
    post weekly_report_path(subscriber.token), params: { on: "0" }
    assert_not subscriber.reload.weekly_report
    post weekly_report_path(subscriber.token), params: { on: "1" }
    assert subscriber.reload.weekly_report
  end

  test "signup sends a welcome email and unsubscribe works by GET and one-click POST" do
    assert_enqueued_emails 1 do
      post subscribers_path, params: { subscriber: { key: Subscriber.form_key(10.seconds.ago), email: "welcome@snowfan.net" } }, as: :turbo_stream
    end
    subscriber = Subscriber.find_by!(email: "welcome@snowfan.net")
    get unsubscribe_path(subscriber.token)
    assert_response :success
    assert subscriber.reload.unsubscribed_at
    subscriber.update_column(:unsubscribed_at, nil)
    post unsubscribe_path(subscriber.token)
    assert_response :success
    assert subscriber.reload.unsubscribed_at
  end

  test "signup without the page key (a script) is answered normally but saves and sends nothing" do
    assert_no_difference -> { Subscriber.count } do
      assert_no_enqueued_emails do
        post subscribers_path, params: { subscriber: { email: "stranger@snowfan.net" } }, as: :turbo_stream
      end
    end
    assert_response :success
    assert_no_difference -> { Subscriber.count } do
      post subscribers_path, params: { subscriber: { email: "fast@snowfan.net", key: Subscriber.form_key } }, as: :turbo_stream
    end
  end

  test "signup that fills the hidden honeypot saves nothing; junk domains get a visible error" do
    key = Subscriber.form_key(10.seconds.ago)
    assert_no_difference -> { Subscriber.count } do
      post subscribers_path, params: { subscriber: { email: "pot@snowfan.net", website_url: "http://spam.biz", key: key } }, as: :turbo_stream
      post subscribers_path, params: { subscriber: { email: "x@mailinator.com", key: key } }, as: :turbo_stream
      post subscribers_path, params: { subscriber: { email: "b@b.com", key: key } }
    end
    assert_match "valid email", flash[:notice]
  end

  test "rack attack caps signups per address and per visitor, using the real IP behind Railway's proxies" do
    Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
    key = Subscriber.form_key(10.seconds.ago)
    3.times { |i| post subscribers_path, params: { subscriber: { email: "victim@snowfan.net", key: key } }, headers: { "X-Forwarded-For" => "1.2.3.#{i}, 9.9.9.9" } }
    post subscribers_path, params: { subscriber: { email: "victim@snowfan.net", key: key } }, headers: { "X-Forwarded-For" => "1.2.3.99, 9.9.9.9" }
    assert_response :too_many_requests
    5.times { |i| post subscribers_path, params: { subscriber: { email: "p#{i}@snowfan.net", key: key } }, headers: { "X-Forwarded-For" => "5.5.5.5, 9.9.9.#{i}" }, env: { "REMOTE_ADDR" => "100.64.0.#{i}" } }
    post subscribers_path, params: { subscriber: { email: "p9@snowfan.net", key: key } }, headers: { "X-Forwarded-For" => "5.5.5.5, 9.9.9.9" }
    assert_response :too_many_requests
  ensure
    Rack::Attack.cache.store = Rails.cache
  end

  test "welcome emails stop at the hourly cap" do
    Subscriber::WELCOMES_PER_HOUR.times { |i| Subscriber.create!(email: "w#{i}@snowfan.net", welcomed_at: Time.current) }
    assert_difference -> { Subscriber.count }, 1 do
      assert_no_enqueued_emails do
        post subscribers_path, params: { subscriber: { email: "late@snowfan.net", key: Subscriber.form_key(10.seconds.ago) } }, as: :turbo_stream
      end
    end
  end
end
