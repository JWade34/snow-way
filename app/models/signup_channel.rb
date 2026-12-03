# Names where a signup came from in plain words ("Google", "ChatGPT", "Boston Globe", "iPhone app"), from the
# first-touch referrer and UTM tags the browser saved on its first visit.
module SignupChannel
  SEARCH = { "Google" => /(^|\.)google\./, "Bing" => /(^|\.)bing\.com$/, "DuckDuckGo" => /(^|\.)duckduckgo\.com$/,
             "Yahoo" => /(^|\.)yahoo\.com$/, "Brave Search" => /(^|\.)search\.brave\.com$/, "Ecosia" => /(^|\.)ecosia\.org$/ }.freeze
  SOCIAL = { "Reddit" => /(^|\.)reddit\.com$/, "Facebook" => /(^|\.)(facebook\.com|fb\.com)$/, "Instagram" => /(^|\.)instagram\.com$/,
             "X" => /(^|\.)(x\.com|t\.co|twitter\.com)$/, "LinkedIn" => /(^|\.)(linkedin\.com|lnkd\.in)$/,
             "YouTube" => /(^|\.)youtube\.com$/, "TikTok" => /(^|\.)tiktok\.com$/, "Threads" => /(^|\.)threads\.net$/ }.freeze

  def self.for(referrer_host:, utm_source:, utm_medium:, app: nil)
    return app if app.present?
    ai = AiReferral.source_for(referrer_host, utm_source)
    return ai == "chatgpt" ? "ChatGPT" : ai.titleize if ai
    src = utm_source.to_s.downcase
    return "Email" if src == "email" || utm_medium.to_s.downcase == "email"
    return "Push notification" if src == "push"
    host = referrer_host.to_s.downcase.delete_prefix("www.")
    [ SEARCH, SOCIAL ].each { |list| list.each { |name, pattern| return name if host.match?(pattern) || src.match?(pattern) || src == name.downcase } }
    return utm_source.to_s.first(60) if utm_source.present?
    host.presence || "Direct"
  end
end
