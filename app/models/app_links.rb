# Links to the native apps once they're in the stores. Set APP_STORE_ID on Railway (the number in the
# App Store link, e.g. 6740000000) and the site switches on its own: Safari's Smart App Banner on every page,
# and "Get the app" buttons on iPhone go straight to the App Store.
module AppLinks
  def self.app_store_id = ENV["APP_STORE_ID"].to_s[/\d{6,}/]
  # Apple's provider token for Fast City LLC (public: it's in every campaign link). With a campaign token (ct), App
  # Store Connect > Analytics > Campaigns counts downloads per placement. Tokens match the PostHog placement names,
  # lowercase channel-placement, 30 chars max (docs/app-store-growth-plan.md, section d).
  PROVIDER_TOKEN = "128066961"

  # Custom product pages (App Store Connect > Custom Product Pages). ppid opens that version of the store page (its
  # own screenshots and promo text), and its installs are counted per page. Use the ppid from the page's "Copy Link",
  # not the ID in App Store Connect's own URL: they differ (fixed 2026-12-12; checked on apps.apple.com).
  PRODUCT_PAGES = {
    epic: "aadcfa12-4621-4fdc-b5ce-ef192339dab6",
    ikon: "f3a104cc-f10b-47bc-a358-e49a343f2605",
    crews: "3af9f830-93c6-448b-92b5-ad69f2dd8ee8",
    colorado: "5b2ab6d4-e989-40f2-a8f1-7fcd31fdc3e3",
    utah: "fcaf52f7-f527-4d37-a816-f1d820d2b526",
    tahoe: "6729df62-3450-4822-84f1-8bc6f949d06e"
  }.freeze
  # Also approved 2026-12-12, for search keywords and outreach links, not mapped to site paths:
  # Snow Forecast e9106f10-34c9-474d-b6d5-5bb8c902fa33, Trips with Friends b51f4573-74d6-4b50-95f0-5be01dcadd17.

  # The product page that fits a site path: pass pages get their pass, crew/plan/trip pages get Ski Crews, and
  # Colorado, Utah and Tahoe pages get their state page.
  def self.product_page_for(path)
    case path.to_s
    when %r{\A/epic} then :epic
    when %r{\A/ikon} then :ikon
    when %r{\A/(crew|plan|trip)(/|\z|\?)} then :crews
    when /\bcolorado\b/ then :colorado
    when /\butah\b/ then :utah
    when /\btahoe\b/ then :tahoe
    end
  end

  def self.app_store_url(ct = nil, page: nil)
    return unless app_store_id
    ppid = PRODUCT_PAGES[page&.to_sym]
    params = []
    params += [ "pt=#{PROVIDER_TOKEN}", "ct=#{ERB::Util.url_encode(ct.to_s[0, 30])}", "mt=8" ] if ct
    params << "ppid=#{ppid}" if ppid
    base = ct ? "https://apps.apple.com/app/apple-store/id#{app_store_id}" : "https://apps.apple.com/app/id#{app_store_id}"
    params.any? ? "#{base}?#{params.join("&")}" : base
  end

  # Google Play (live 2026-12-07). The campaign rides in Play's install referrer as utm_campaign, so Play Console's
  # acquisition report shows which page sent each install.
  PLAY_PACKAGE = "app.snowway"
  def self.play_store_url(campaign = nil)
    base = "https://play.google.com/store/apps/details?id=#{PLAY_PACKAGE}"
    campaign ? "#{base}&referrer=#{ERB::Util.url_encode("utm_source=snowway&utm_campaign=#{campaign.to_s[0, 30]}")}" : base
  end

  # Safari's Smart App Banner tags its installs too.
  def self.banner_content = app_store_id && "app-id=#{app_store_id}, affiliate-data=ct=web-banner&pt=#{PROVIDER_TOKEN}"

  # The first App Store build that opens crew and resort links in the app (universal links). Until it's live,
  # "Open in the SnowWay app" stays hidden, since the link would only reopen Safari. 1.0.2 approved 2026-12-01.
  UNIVERSAL_LINKS_LIVE = true
end
