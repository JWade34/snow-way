require "test_helper"
require "minitest/mock"

class GrowthTest < ActionDispatch::IntegrationTest
  setup do
    @previous = ENV["ADMIN_PASSWORD"]
    ENV["ADMIN_PASSWORD"] = "test-admin-password-123"
    @auth = { "HTTP_AUTHORIZATION" => ActionController::HttpAuthentication::Basic.encode_credentials("justin", "test-admin-password-123") }
  end

  teardown { ENV["ADMIN_PASSWORD"] = @previous }

  test "affiliate click beacon records page and merchant, ignores bots and junk" do
    post "/t/a", params: { page: "/guides/snowboard-boots", href: "https://www.rei.com/search?q=boots", label: "Shop boots" }
    assert_response :no_content
    click = AffiliateClick.last
    assert_equal [ "/guides/snowboard-boots", "rei", "Shop boots" ], [ click.page_path, click.merchant, click.label ]

    post "/t/a", params: { page: "/resorts/vail", href: "https://www.amazon.com/s?k=socks", label: "Ski socks", placement: "resort_top_gear" }
    assert_equal "resort_top_gear", AffiliateClick.last.placement
    post "/t/a", params: { page: "/resorts/vail", href: "https://www.amazon.com/s?k=socks", placement: "<script>" }
    assert_nil AffiliateClick.last.placement

    assert_no_difference -> { AffiliateClick.count } do
      post "/t/a", params: { page: "/x", href: "https://rei.com" }, headers: { "User-Agent" => "Googlebot/2.1" }
      post "/t/a", params: { page: "javascript:alert(1)", href: "https://rei.com" }
    end
  end

  test "signups remember the page they came from" do
    post "/subscribers", params: { subscriber: { email: "a@snowfan.net", key: Subscriber.form_key(10.seconds.ago) } }, headers: { "Referer" => "https://www.example.com/resorts/vail" }
    assert_equal "/resorts/vail", Subscriber.find_by(email: "a@snowfan.net").page_path
  end

  test "growth tab and weekly email show the funnel by page" do
    day = GrowthReport.last_week.range.last
    SearchStat.store!([
      { date: day, source: "google", page: "/resorts/vail", query: "", clicks: 12, impressions: 400, position: 6.2 },
      { date: day, source: "google", page: "/resorts/vail", query: "vail snow forecast", clicks: 10, impressions: 300, position: 5.0 },
      { date: day, source: "google", page: "/guides/japan", query: "skiing in japan", clicks: 0, impressions: 50, position: 24.0 },
      { date: day, source: "bing", page: "/resorts/vail", query: "", clicks: 3, impressions: 40, position: 4.0 }
    ])
    AffiliateClick.create!(page_path: "/resorts/vail", merchant: "lodging", created_at: day.noon)

    get "/admin/growth?days=28", headers: @auth
    assert_response :success
    assert_includes response.body, "/resorts/vail"
    assert_includes response.body, "skiing in japan"

    report = GrowthReport.last_week
    vail = report.pages.find { |p| p.path == "/resorts/vail" }
    assert_equal [ 440, 15, 1 ], [ vail.impressions, vail.clicks, vail.affiliate_clicks ]
    assert_equal 6.2, vail.position

    mail = GrowthMailer.weekly(report)
    assert_includes mail.subject, "15 search clicks"
    assert_includes mail.body.encoded, "Search impressions: 440"
  end

  test "weekly email reminds about affiliate applications until their env var is set" do
    original = ENV.delete("AVANTLINK_WEBSITE_ID")
    assert_includes GrowthMailer.weekly.body.encoded, "AvantLink"
    ENV["AVANTLINK_WEBSITE_ID"] = "12345"
    assert_not_includes GrowthMailer.weekly.body.encoded, "AvantLink"
  ensure
    original ? ENV["AVANTLINK_WEBSITE_ID"] = original : ENV.delete("AVANTLINK_WEBSITE_ID")
  end

  test "an override replaces the page title and the changes page lists it" do
    SeoOverride.create!(path: "/resorts/vail", title: "Vail Snow Report Override Title | SnowWay")
    SiteChange.create!(path: "/resorts/vail", kind: "title", after_value: "Vail Snow Report Override Title | SnowWay", reason: "test", status: "proposed")
    get "/resorts/vail"
    assert_includes response.body, "<title>Vail Snow Report Override Title | SnowWay</title>"
    get "/admin/changes", headers: @auth
    assert_response :success
    assert_includes response.body, "Waiting for your OK"
  end

  test "loop feed needs the token or admin login" do
    ENV["LOOP_API_TOKEN"] = "loop-token-for-tests-123456"
    get "/admin/loop.json"
    assert_response :unauthorized
    get "/admin/loop.json", headers: { "Authorization" => "Bearer wrong" }
    assert_response :unauthorized
    get "/admin/loop.json", headers: { "Authorization" => "Bearer loop-token-for-tests-123456" }
    assert_response :success
    body = JSON.parse(response.body)
    assert body.key?("pages")
    assert_equal %w[app_first_downloads crew_members crews email_reachable email_subscribers], body["audience"].keys.grep(/email|crew|app_first/).sort
    assert_equal %w[bing bing_submit google_removed_sitemap google_sitemap indexnow_forecasts_sent_on], body["indexing"].keys.sort
  ensure
    ENV.delete("LOOP_API_TOKEN")
  end

  test "focus clicks group the forecast, near-me and weather pages, last 7 days vs the 7 before" do
    day = Date.new(2026, 12, 11)
    SearchStat.store!([
      { date: day, source: "google", page: "/ski-resorts/colorado", query: "", clicks: 4, impressions: 100, position: 10.0 },
      { date: day - 8, source: "google", page: "/ski-resorts/colorado", query: "", clicks: 1, impressions: 50, position: 20.0 },
      { date: day, source: "google", page: "/resorts/vail", query: "", clicks: 2, impressions: 40, position: 8.0 },
      { date: day, source: "google", page: "/resorts/vail/weather", query: "", clicks: 3, impressions: 60, position: 12.0 },
      { date: day, source: "google", page: "/ski-resorts-near-syracuse", query: "", clicks: 5, impressions: 30, position: 6.0 },
      { date: day, source: "google", page: "/guides/best-ski-brands", query: "", clicks: 0, impressions: 900, position: 4.0 }
    ])
    f = GrowthReport.focus_clicks(day)
    assert_equal({ clicks: 4, impressions: 100, position: 10.0 }, f["region_forecast"]["last_7"])
    assert_equal 1, f["region_forecast"]["prior_7"][:clicks]
    assert_equal 2, f["resort_forecast"]["last_7"][:clicks]
    assert_equal 3, f["resort_weather"]["last_7"][:clicks]
    assert_equal 5, f["near_me"]["last_7"][:clicks]
    assert_equal 14, f["all"]["last_7"][:clicks]
  end

  test "audience counts each email once and lists the parts of the 1,000 goal" do
    Subscriber.create!(email: "a@snowfan.net")
    Subscriber.create!(email: "a@snowfan.net", resort: Resort.first) if Resort.any?
    Subscriber.create!(email: "gone@snowfan.net", unsubscribed_at: Time.current)
    crew = Crew.create!(name: "Shredders")
    crew.members.create!(name: "Bo", member_token: "t1", email: "bo@snowfan.net")
    crew.members.create!(name: "Al", member_token: "t2", email: "a@snowfan.net")
    AppStoreStat.store!([ { date: Date.current - 3, metric: "first_downloads", dimension: "", value: 5 } ])
    a = GrowthReport.audience
    assert_equal 1, a[:email_subscribers]
    assert_equal 2, a[:email_reachable] # a@ is a subscriber and a crew member, counted once
    assert_equal [ 1, 2, 5 ], a.values_at(:crews, :crew_members, :app_first_downloads)
    assert_equal 9, a[:reach_ceiling]
    assert_equal 5, a[:last_7_days][:app_first_downloads]
  end

  test "loop feed ranks pages that convert below average and lists uncited AI questions" do
    day = Date.current - 2
    SearchStat.store!([
      { date: day, source: "google", page: "/guides/a", query: "", clicks: 100, impressions: 2000, position: 5.0 },
      { date: day, source: "google", page: "/guides/b", query: "", clicks: 100, impressions: 2000, position: 5.0 },
      { date: day, source: "google", page: "/guides/tiny", query: "", clicks: 3, impressions: 90, position: 9.0 }
    ])
    4.times { |i| Subscriber.create!(email: "s#{i}@snowfan.net", page_path: "/guides/a", created_at: day.noon) }
    6.times { AffiliateClick.create!(page_path: "/guides/a", merchant: "rei", created_at: day.noon) }
    AiCitationCheck.create!(checked_on: day, engine: "chatgpt-search", query: "aspen vs vail", cited: false,
                            sources: [ "https://www.onthesnow.com/x", "https://onthesnow.com/y" ])
    AiCitationCheck.create!(checked_on: day, engine: "gemini", query: "aspen vs vail", cited: false, sources: [])
    AiCitationCheck.create!(checked_on: day, engine: "gemini", query: "best powder", cited: true, snowway_urls: [ "https://snowway.app/x" ])

    conv = GrowthReport.trailing(28).conversion_targets
    assert_equal({ signups_per_100: 1.97, affiliate_per_100: 2.96, min_clicks: 15 }, conv[:site]) # every page's clicks count
    assert_equal [ "/guides/b" ], conv[:pages].map { |p| p[:path] } # /guides/a beats the average, tiny is too small
    assert_equal [ 2.0, 3.0 ], conv[:pages].first.values_at(:missed_signups, :missed_affiliate_clicks)

    gaps = GrowthReport.citation_gaps
    assert_equal [ "aspen vs vail" ], gaps.map { |g| g[:query] }
    assert_equal({ "onthesnow.com" => 2 }, gaps.first[:cited_instead])
  end

  test "site signup average counts signups on small pages, so big pages with none are flagged" do
    day = Date.current - 2
    SearchStat.store!([
      { date: day, source: "google", page: "/guides/socks", query: "", clicks: 40, impressions: 2000, position: 9.0 },
      { date: day, source: "google", page: "/resorts/schweitzer", query: "", clicks: 4, impressions: 90, position: 9.0 },
      { date: day, source: "google", page: "/resorts/ober-mountain", query: "", clicks: 6, impressions: 90, position: 9.0 }
    ])
    Subscriber.create!(email: "a@snowfan.net", page_path: "/resorts/schweitzer", created_at: day.noon)
    Subscriber.create!(email: "b@snowfan.net", page_path: "/resorts/ober-mountain", created_at: day.noon)

    conv = GrowthReport.trailing(28).conversion_targets
    assert_equal 4.0, conv[:site][:signups_per_100]
    assert_equal [ "/guides/socks" ], conv[:pages].map { |p| p[:path] }
    assert_equal 1.6, conv[:pages].first[:missed_signups]
  end

  test "Monday email lists signups by page and the busiest pages with none" do
    day = Date.current - 2
    SearchStat.store!([ { date: day, source: "google", page: "/guides/best-heated-socks", query: "", clicks: 40, impressions: 900, position: 9.0 },
                        { date: day, source: "google", page: "/resorts/schweitzer", query: "", clicks: 4, impressions: 90, position: 9.0 } ])
    Subscriber.create!(email: "a@snowfan.net", page_path: "/resorts/schweitzer", landing_path: "/where-is-it-snowing", platform: "web", created_at: day.noon)
    Subscriber.create!(email: "b@snowfan.net", page_path: nil, platform: "ios", created_at: day.noon)
    report = GrowthReport.new((Date.current - 7)..(Date.current - 1))
    su = report.signups_by_page
    assert_equal 2, su[:total]
    assert_equal({ "/resorts/schweitzer" => 1, "(no page: app or email)" => 1 }, su[:by_page])
    assert_equal({ "/where-is-it-snowing" => 1 }, su[:by_landing])
    assert_equal({ "/guides/best-heated-socks" => 40 }, su[:no_signups])
    body = GrowthMailer.weekly(report).body.to_s
    assert_includes body, "Signups by page this week: 2 signups"
    assert_includes body, "/guides/best-heated-socks (40 clicks)"
  end

  test "ChatGPT citation check goes through DataForSEO when it's set up" do
    ENV["DATAFORSEO_LOGIN"] = "login"
    ENV["DATAFORSEO_PASSWORD"] = "pw"
    ENV["OPENAI_API_KEY"] = "sk-test"
    assert_equal AiCitations.method(:ask_chatgpt), AiCitations.engines["chatgpt-search"]
    ENV.delete("DATAFORSEO_LOGIN")
    assert_equal AiCitations.method(:ask_openai), AiCitations.engines["chatgpt-search"]
  ensure
    %w[DATAFORSEO_LOGIN DATAFORSEO_PASSWORD OPENAI_API_KEY].each { |k| ENV.delete(k) }
  end

  test "Google AI Mode and Grok answers are read for snowway.app citations" do
    mode = { "result" => [ { "items" => [ { "type" => "ai_overview", "markdown" => "Alta leads ([SnowWay](https://snowway.app/where-is-it-snowing)).",
                                              "references" => [ { "url" => "https://opensnow.com/x", "domain" => "opensnow.com" } ] } ] } ] }
    AiCitations.stub(:dataforseo, ->(path, _task) { assert_equal "serp/google/ai_mode/live/advanced", path; mode }) do
      answer = AiCitations.ask_ai_mode("where is it snowing")
      assert_equal [ "https://opensnow.com/x", "https://snowway.app/where-is-it-snowing" ], answer[:sources]
    end
    grok = { "output" => [ { "type" => "message", "content" => [ { "text" => "Alta.", "annotations" => [ { "type" => "url_citation", "url" => "https://snowway.app/resorts/alta" } ] } ] } ],
             "citations" => [ "https://read-not-cited.com" ] }
    AiCitations.stub(:post, ->(url, _key, payload) { assert_equal "https://api.x.ai/v1/responses", url; assert_equal [ { type: "web_search" } ], payload[:tools]; grok }) do
      assert_equal [ "https://snowway.app/resorts/alta" ], AiCitations.ask_grok("q")[:sources]
    end
    ENV["DATAFORSEO_LOGIN"] = "l"
    ENV["DATAFORSEO_PASSWORD"] = "p"
    assert_includes AiCitations.engines.keys, "google-ai-mode"
    assert_not_includes AiCitations.engines.keys, "grok" # until XAI_API_KEY is set
    ENV["XAI_API_KEY"] = "xai-test"
    assert_includes AiCitations.engines.keys, "grok"
  ensure
    %w[DATAFORSEO_LOGIN DATAFORSEO_PASSWORD XAI_API_KEY].each { |k| ENV.delete(k) }
  end

  test "state best-time pages 404 for states without enough measured resorts" do
    get "/best-time-to-ski-in-nowhere"
    assert_response :not_found
  end

  test "when-does-it-snow study page answers from measured monthly snow" do
    timing = SnowTiming.new("Colorado", [ resorts(:vail) ])
    assert_equal 1, timing.snowiest_month # Vail's station: most new-snow water in January
    assert_in_delta 100, timing.share.values.sum, 2
    SnowTiming.stub(:all, [ timing ]) do
      get "/when-does-it-snow-in-colorado"
      assert_response :success
      assert_select "h1", "When does it snow in Colorado?"
      assert_select ".tldr", /January is the snowiest month/
      assert_includes response.body, "FAQPage"
      assert_includes response.body, "Dataset"
      assert_select "table tbody tr", minimum: 7
      assert_select "[data-controller~=inline-signup], form[action='/subscribers']", minimum: 1
      get "/llms.txt"
      assert_includes response.body, "/when-does-it-snow-in-colorado"
    end
    get "/when-does-it-snow-in-nowhere"
    assert_response :not_found
  end

  test "white Christmas odds page answers from measured Christmas snow" do
    rows = WhiteChristmas.rows
    assert rows.any?
    assert rows.all? { |r| PowderOdds.measured(r.resort) } # measured stations only, never model estimates
    assert rows.each_cons(2).all? { |a, b| a.deep >= b.deep }
    get "/white-christmas-odds"
    assert_response :success
    assert_select "h1", "White Christmas odds at ski resorts"
    assert_select ".tldr", /had snow on the ground every Christmas/
    assert_includes response.body, "FAQPage"
    assert_includes response.body, "Dataset"
    assert_select "table tbody tr", minimum: rows.size
    assert_select "[data-controller~=inline-signup], form[action='/subscribers']", minimum: 1
    get "/best-ski-resorts-for-christmas"
    assert_select "a[href='/white-christmas-odds']"
    get "/llms.txt"
    assert_includes response.body, "/white-christmas-odds"
    get "/sitemap.xml"
    assert_includes response.body, "/white-christmas-odds"
  end

  test "MLK and Presidents' Day pages answer from measured holiday weekend snow" do
    assert_equal Date.new(2027, 1, 18), HolidaySnow.monday("mlk", 2027)
    assert_equal Date.new(2027, 2, 15), HolidaySnow.monday("presidents", 2027)
    HolidaySnow.all.each do |h|
      rows = HolidaySnow.rows(h.key)
      assert rows.any?
      assert rows.all? { |r| PowderOdds.measured(r.resort) }
      get h.path
      assert_response :success
      assert_select "h1", "#{h.name} skiing: where the snow is best"
      assert_select ".tldr", /new snow on at least one day/
      assert_includes response.body, "FAQPage"
      assert_includes response.body, "Dataset"
      assert_select "table tbody tr", minimum: rows.size
      assert_select "[data-controller~=inline-signup], form[action='/subscribers']", minimum: 1
      get "/llms.txt"
      assert_includes response.body, h.path
      get "/sitemap.xml"
      assert_includes response.body, h.path
    end
    get "/ski-pass-blackout-dates"
    assert_select "a[href='/mlk-weekend-skiing']"
  end

  test "pass price dates page and booking guide render with sourced prices" do
    get "/when-do-ski-pass-prices-go-up"
    assert_response :success
    assert_select "h1", /When do ski pass prices go up/
    assert_includes response.body, "\$1,089"
    assert_includes response.body, "FAQPage"
    travel_to Date.new(2026, 12, 8) do
      get "/when-do-ski-pass-prices-go-up"
      assert_includes response.body, "went off sale after December 6"
    end
    get "/guides/best-time-to-book-a-ski-trip"
    assert_response :success
    assert_includes response.body, "second and third weeks of January"
  end

  test "the site installs as an app: manifest, service worker, icons and the /app page" do
    get "/manifest.json"
    assert_response :success
    manifest = JSON.parse(response.body)
    assert_equal [ "SnowWay", "standalone" ], manifest.values_at("short_name", "display")
    manifest["icons"].each { |i| assert File.exist?(Rails.root.join("public", i["src"].delete_prefix("/"))), i["src"] }
    Array(manifest["screenshots"]).each { |i| assert File.exist?(Rails.root.join("public", i["src"].delete_prefix("/"))), i["src"] }
    get "/service-worker.js"
    assert_response :success
    assert_includes response.body, "offline.html"
    assert File.exist?(Rails.root.join("public/offline.html"))
    get "/app"
    assert_response :success
    assert_select "h1", /Find the powder/
    assert_includes response.body, "WebApplication"
    get "/"
    assert_select "link[rel=manifest][href=\"/manifest.json\"]"
    assert_select "header [data-install-target=button]"
    assert_select "footer a[href=\"/privacy\"]"
    get "/privacy"
    assert_response :success
    assert_includes response.body, "never sell your personal information"
  end

  test "social cards render as PNGs" do
    %w[report brand calendar].each do |kind|
      get "/social/#{kind}.png", params: { size: "story" }
      assert_response :success
      assert_equal "image/png", response.media_type
      assert_equal "\x89PNG".b, response.body.b[0, 4]
    end
  end

  test "thursday email drafts a reddit post from the powder report" do
    data = { "tracked" => 179, "snowing_count" => 40, "top" => [
      { "name" => "Stowe", "region" => "Vermont", "inches" => 12.4 }, { "name" => "Jay Peak", "region" => "Vermont", "inches" => 10.0 },
      { "name" => "Mt. Baker", "region" => "Washington", "inches" => 9.0 }, { "name" => "Sugarbush", "region" => "Vermont", "inches" => 8.0 },
      { "name" => "Alta", "region" => "Utah", "inches" => 7.0 } ] }
    body = GrowthMailer.thursday_post(data).body.encoded
    assert_includes body, "Stowe leads with 12\" forecast"
    assert_includes body, "1. Stowe (VT) 12\""
    assert_includes body, "Vermont has 3 of the top 10"
    assert_includes body, "snowway.app/social/report.png"
  end

  test "social planner fills the week and the admin queue lists it" do
    travel_to Time.find_zone("America/Denver").local(2026, 11, 8, 0, 30) do # a Sunday
      SocialPlanner.plan_week!
      assert_equal 7, SocialPost.where(kind: "report", format: "story").count
      assert_equal 1, SocialPost.where(kind: "report", format: "post").count
      tips = SocialPost.where(kind: "tip").order(:scheduled_for)
      assert_equal 4, tips.count, "Sunday, Monday, Wednesday and Saturday"
      assert_equal "trip", tips.first.tip["category"]
      assert tips.first.scheduled_for.sunday?
      assert_equal 4, tips.map(&:tip_slug).uniq.size
      SocialPlanner.plan_week!
      assert_equal 12, SocialPost.count, "re-running doesn't duplicate"
      assert_includes tips.first.caption_text, "snowway.app/guides/"
      get "/admin/social", headers: @auth
      assert_response :success
      assert_includes response.body, "Meta isn't connected yet"
      get tips.first.image_url(host: "")
      assert_response :success
    end
  end

  test "publish job does nothing until Meta is connected" do
    SocialPost.create!(kind: "brand", format: "post", scheduled_for: 1.minute.ago)
    SocialPublishJob.perform_now
    assert_equal "queued", SocialPost.last.status
  end

  test "AI referrals are counted by source and shown in admin" do
    get "/resorts/vail", headers: { "HTTP_REFERER" => "https://chatgpt.com/" }
    get "/resorts/vail?utm_source=chatgpt.com"
    get "/resorts/vail", headers: { "HTTP_REFERER" => "https://www.perplexity.ai/search?q=x" }
    get "/resorts/vail", headers: { "HTTP_REFERER" => "https://www.google.com/" }
    assert_equal({ "chatgpt" => 2, "perplexity" => 1 }, AiReferral.totals_by_source)
    get "/admin/ai", headers: @auth
    assert_response :success
    assert_select "h1", "AI visibility"
  end

  test "AI citation check records whether snowway.app is cited" do
    AiCitations.record("perplexity", "vail snow forecast", Date.current) { { text: "SnowWay says 10 inches", sources: [ "https://snowway.app/resorts/vail", "https://www.opensnow.com/x" ] } }
    AiCitations.record("perplexity", "aspen vs vail", Date.current) { raise "HTTP 401" }
    checks = AiCitationCheck.latest_run.to_a
    assert_equal 50, AiCitationCheck.rate(checks.select(&:cited) + checks.reject(&:cited).reject(&:error) + [ AiCitationCheck.new(cited: false) ])
    assert checks.find(&:cited).mentioned
    assert_equal({ "opensnow.com" => 1 }, AiCitationCheck.competitors(checks))
    assert_nothing_raised { AiCitationJob.perform_now }
  end

  test "assetlinks.json is valid JSON and lists the Play signing key once it's set" do
    get "/.well-known/assetlinks.json"
    assert_response :success
    assert_equal [], response.parsed_body
    ENV["ANDROID_CERT_SHA256"] = "AA:BB, CC:DD"
    get "/.well-known/assetlinks.json"
    target = response.parsed_body.first["target"]
    assert_equal "app.snowway", target["package_name"]
    assert_equal %w[AA:BB CC:DD], target["sha256_cert_fingerprints"]
  ensure
    ENV.delete("ANDROID_CERT_SHA256")
  end

  test "Monday email flags a page whose impressions fell 30%+ before its clicks did, and a page that vanished from search" do
    report = GrowthReport.new(Date.new(2026, 11, 23)..Date.new(2026, 11, 29))
    SearchStat.store!([
      { date: Date.new(2026, 11, 18), source: "google", page: "/sliding", query: "", clicks: 3, impressions: 900, position: 8 },
      { date: Date.new(2026, 11, 25), source: "google", page: "/sliding", query: "", clicks: 3, impressions: 400, position: 12 },
      { date: Date.new(2026, 11, 18), source: "google", page: "/gone", query: "", clicks: 30, impressions: 1200, position: 4 },
      { date: Date.new(2026, 11, 25), source: "google", page: "/steady", query: "", clicks: 3, impressions: 900, position: 8 }
    ])
    slipping = report.pages.select(&:decaying?).map(&:path)
    assert_equal %w[/gone /sliding], slipping.sort
    body = GrowthMailer.weekly(report).body.to_s
    assert_match "/sliding: 3 → 3 clicks, 900 → 400 impressions", body
    assert_match "/gone: 30 → 0 clicks", body
  end

  test "a signup stores where that browser first came from" do
    post "/subscribers", params: { subscriber: { email: "touch@snowfan.net", key: Subscriber.form_key(10.seconds.ago),
      first_touch: { ref: "chatgpt.com", utm_source: "chatgpt.com", landing: "/resorts/vail" } } }
    s = Subscriber.find_by(email: "touch@snowfan.net")
    assert_equal "ChatGPT", s.channel
    assert_equal "/resorts/vail", s.landing_path
    assert_equal "Website", s.platform
    post "/subscribers", params: { subscriber: { email: "goog@snowfan.net", key: Subscriber.form_key(10.seconds.ago), first_touch: { ref: "www.google.com", landing: "javascript:x" } } }
    s = Subscriber.find_by(email: "goog@snowfan.net")
    assert_equal "Google", s.channel
    assert_nil s.landing_path
    post "/subscribers", params: { subscriber: { email: "direct@snowfan.net", key: Subscriber.form_key(10.seconds.ago) } }
    assert_equal "Direct", Subscriber.find_by(email: "direct@snowfan.net").channel
    assert_equal "Reddit", SignupChannel.for(referrer_host: "old.reddit.com", utm_source: nil, utm_medium: nil)
    assert_equal "Email", SignupChannel.for(referrer_host: nil, utm_source: "email", utm_medium: "weekly")
  end

  test "share visits, share taps and forecaster clicks are counted for the Monday scoreboard, bots ignored" do
    get "/where-is-it-snowing", params: { utm_source: "share", utm_medium: "social", utm_campaign: "storm_card" }
    get "/where-is-it-snowing", params: { utm_source: "share", utm_campaign: "storm_card" }, headers: { "User-Agent" => "facebookexternalhit/1.1" }
    get "/where-is-it-snowing", params: { utm_source: "google" }
    post "/t/tally", params: { kind: "share", key: "crew_invite" }
    post "/t/tally", params: { kind: "forecaster", key: "Seth's Weather Reports" }
    post "/t/tally", params: { kind: "nope", key: "x" }
    assert_response :no_content

    week = Date.current.all_week
    assert_equal({ "storm_card" => 1 }, DailyTally.by_key("share_visit", week))
    assert_equal 1, DailyTally.total("share_click", week)
    assert_equal({ "seth's weather reports" => 1 }, DailyTally.by_key("forecaster_click", week))
    assert_equal 3, DailyTally.count

    report = GrowthReport.new(Date.current - 6..Date.current)
    body = GrowthMailer.weekly(report).body.to_s
    assert_match "Season scoreboard", body
    assert_match "Visits from shares: 1 (0) · storm_card 1", body
    assert_match "Sent to forecasters: seth's weather reports 1", body
  end
  test "backlink snapshot counts quality sites and lists ones that are new since last week" do
    BacklinkSnapshot.create!(checked_on: Date.new(2026, 12, 6), referring_domains: 74, quality_domains: 1, domains: [ { "domain" => "justinmckelvey.com" } ])
    calls = []
    fake = lambda do |path, task|
      calls << task
      assert_equal "backlinks/referring_domains/live", path
      if task[:filters]
        { "result" => [ { "total_count" => 2, "items" => [ { "domain" => "summitdaily.com", "first_seen" => "2026-12-10 08:00:00 +00:00" }, { "domain" => "justinmckelvey.com", "first_seen" => "2026-05-06" } ] } ] }
      else
        { "result" => [ { "total_count" => 80 } ] }
      end
    end
    AiCitations.stub(:dataforseo?, true) do
      AiCitations.stub(:dataforseo, fake) { BacklinkSnapshot.record!(Date.new(2026, 12, 13)) }
    end
    snap = BacklinkSnapshot.latest
    assert_equal [ 80, 2 ], [ snap.referring_domains, snap.quality_domains ]
    assert_equal [ "<", 30 ], calls.last[:filters].last(2)
    assert_equal [ "summitdaily.com" ], snap.new_domains.map { |d| d["domain"] }

    links = GrowthInitiative.all.find { |i| i.goal == "links" }
    assert_equal 2, links.stats[:quality_domains]
    assert_equal 2 - links.baseline, links.stats[:change]
  end

  test "growth initiatives score their pages since launch and show in the Monday email" do
    map = GrowthInitiative.all.find { |i| i.key == "snow-map" }
    SearchStat.create!(date: map.launched_on + 1, source: "google", page: "/snow-forecast-map", query: "", clicks: 3, impressions: 40)
    Subscriber.create!(email: "map@snowfan.net", page_path: "/snow-forecast-map", created_at: (map.launched_on + 1).noon)
    s = map.stats(map.launched_on + 3)
    assert_equal [ 40, 3, 1, "1 of 1" ], [ s[:impressions], s[:clicks], s[:signups], s[:pages_in_search] ]
    body = GrowthMailer.weekly.body.encoded
    assert_includes body, "Growth pushes, scored since launch"
    assert_includes body, "Snow forecast map"
  end
end
