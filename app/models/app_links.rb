# Links to the native apps once they're in the stores. Set APP_STORE_ID on Railway (the number in the
# App Store link, e.g. 6740000000) and the site switches on its own: Safari's Smart App Banner on every page,
# and "Get the app" buttons on iPhone go straight to the App Store.
module AppLinks
  def self.app_store_id = ENV["APP_STORE_ID"].to_s[/\d{6,}/]
  def self.app_store_url = app_store_id && "https://apps.apple.com/app/id#{app_store_id}"

  # The first App Store build that opens crew and resort links in the app (universal links). Until it's live,
  # "Open in the SnowWay app" stays hidden, since the link would only reopen Safari. Flip to true once 1.0.2 is out.
  UNIVERSAL_LINKS_LIVE = false
end
