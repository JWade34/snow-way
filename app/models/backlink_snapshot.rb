# Weekly count of sites linking to snowway.app (DataForSEO backlinks index). "Quality" leaves out the spam directories
# that link to everything (backlinks spam score 30+), which is most of the raw count: Bing Webmaster's "not enough
# quality inbound links" warning is about the quality number. domains holds the quality ones with first-seen dates.
class BacklinkSnapshot < ApplicationRecord
  TARGET = "snowway.app".freeze
  SPAM_SCORE = 30

  def self.latest = order(:checked_on).last
  def self.previous = order(:checked_on).offset(1).last

  def self.record!(today = Date.current)
    return unless AiCitations.dataforseo?
    all = AiCitations.dataforseo("backlinks/referring_domains/live", { target: TARGET, limit: 1 })
    total = all.dig("result", 0, "total_count").to_i
    good = AiCitations.dataforseo("backlinks/referring_domains/live",
      { target: TARGET, limit: 1000, filters: [ "backlinks_spam_score", "<", SPAM_SCORE ], order_by: [ "first_seen,desc" ] })
    items = Array(good.dig("result", 0, "items")).map { |i| { "domain" => i["domain"], "first_seen" => i["first_seen"].to_s[0, 10] } }
    find_or_initialize_by(checked_on: today).tap do |s|
      s.update!(referring_domains: total, quality_domains: good.dig("result", 0, "total_count").to_i, domains: items)
    end
  end

  # Quality domains in this snapshot that the one before didn't have.
  def new_domains
    before = self.class.where(checked_on: ...checked_on).order(:checked_on).last
    return domains unless before
    old = before.domains.map { |d| d["domain"] }
    domains.reject { |d| old.include?(d["domain"]) }
  end
end
