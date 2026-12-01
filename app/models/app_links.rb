# Links to the native apps once they're in the stores. Set APP_STORE_ID on Railway (the number in the
# App Store link, e.g. 6740000000) and the site switches on its own: Safari's Smart App Banner on every page,
# and "Get the app" buttons on iPhone go straight to the App Store.
module AppLinks
  def self.app_store_id = ENV["APP_STORE_ID"].to_s[/\d{6,}/]
  # Apple's provider token for Fast City LLC (public: it's in every campaign link). With a campaign token (ct), App
  # Store Connect > Analytics > Campaigns counts downloads per placement. Tokens match the PostHog placement names,
  # lowercase channel-placement, 30 chars max (docs/app-store-growth-plan.md, section d).
  PROVIDER_TOKEN = "128066961"

  def self.app_store_url(ct = nil)
    return unless app_store_id
    return "https://apps.apple.com/app/id#{app_store_id}" unless ct
    "https://apps.apple.com/app/apple-store/id#{app_store_id}?pt=#{PROVIDER_TOKEN}&ct=#{ERB::Util.url_encode(ct.to_s[0, 30])}&mt=8"
  end

  # Safari's Smart App Banner tags its installs too.
  def self.banner_content = app_store_id && "app-id=#{app_store_id}, affiliate-data=ct=web-banner&pt=#{PROVIDER_TOKEN}"

  # The first App Store build that opens crew and resort links in the app (universal links). Until it's live,
  # "Open in the SnowWay app" stays hidden, since the link would only reopen Safari. 1.0.2 approved 2026-12-01.
  UNIVERSAL_LINKS_LIVE = true
end
