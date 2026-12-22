require "net/http"
require "json"

# Pulls Bing Webmaster Tools page and query stats. ENV["BING_WEBMASTER_API_KEY"]
# (Bing Webmaster Tools → Settings → API access). Bing reports in roughly weekly buckets,
# so rows land on the bucket's date.
class BingWebmaster
  SITE = "https://snowway.app/".freeze
  API = "https://ssl.bing.com/webmaster/api.svc/json".freeze

  def self.configured?
    ENV["BING_WEBMASTER_API_KEY"].present?
  end

  def daily_rows
    pages = call("GetPageStats").map { |r| row(r, page: path(r["Query"]), query: "") }
    queries = call("GetQueryStats").map { |r| row(r, page: "", query: r["Query"].to_s.truncate(255, omission: "")) }
    pages + queries
  end

  # Site-level numbers the growth loop reads: pages in Bing's index, crawl activity, links Bing sees, and 28-day
  # impressions and clicks from the daily totals (GetPageStats only returns the top pages, so it undercounts).
  def site_status
    crawl = call("GetCrawlStats").max_by { |r| date(r["Date"]) } || {}
    traffic = call("GetRankAndTrafficStats").sort_by { |r| date(r["Date"]) }
    last_day = traffic.last && date(traffic.last["Date"])
    recent = last_day ? traffic.select { |r| (last_day - date(r["Date"])).to_i < 28 } : []
    { "as_of" => last_day, "in_index" => crawl["InIndex"].to_i, "crawled_pages" => crawl["CrawledPages"].to_i,
      "inlinks" => crawl["InLinks"].to_i, "crawl_errors" => crawl["CrawlErrors"].to_i,
      "impressions_28d" => recent.sum { |r| r["Impressions"].to_i }, "clicks_28d" => recent.sum { |r| r["Clicks"].to_i } }
  end

  # URLs Bing will still take today through the URL Submission API (0 once today's quota is used).
  def submission_quota
    uri = URI("#{API}/GetUrlSubmissionQuota?siteUrl=#{CGI.escape(SITE)}&apikey=#{ENV.fetch("BING_WEBMASTER_API_KEY")}")
    response = Net::HTTP.get_response(uri)
    raise "Bing GetUrlSubmissionQuota HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)
    data = JSON.parse(response.body)["d"] || {}
    @monthly_submission_quota = data["MonthlyQuota"]&.to_i
    data["DailyQuota"].to_i
  end

  # What GetUrlSubmissionQuota said was left this month (set by submission_quota). Bing has a monthly cap too, and
  # a used-up month reads as a daily quota of 0, which would explain "daily quota already used" five mornings in 8.
  attr_reader :monthly_submission_quota

  # Bing's URL Submission API (100 URLs a day for this site). A second way in besides IndexNow.
  def submit_urls(urls)
    uri = URI("#{API}/SubmitUrlBatch?apikey=#{ENV.fetch("BING_WEBMASTER_API_KEY")}")
    response = Net::HTTP.post(uri, { siteUrl: SITE, urlList: urls }.to_json, "Content-Type" => "application/json; charset=utf-8")
    raise "Bing SubmitUrlBatch HTTP #{response.code}: #{response.body.to_s.truncate(200)}" unless response.is_a?(Net::HTTPSuccess)
    true
  end

  # Tells Bing about a sitemap (SubmitFeed). Bing gets /sitemap-all.xml: every indexable page, not only Google's core.
  def submit_feed(feed_url)
    uri = URI("#{API}/SubmitFeed?apikey=#{ENV.fetch("BING_WEBMASTER_API_KEY")}")
    response = Net::HTTP.post(uri, { siteUrl: SITE, feedUrl: feed_url }.to_json, "Content-Type" => "application/json; charset=utf-8")
    raise "Bing SubmitFeed HTTP #{response.code}: #{response.body.to_s.truncate(200)}" unless response.is_a?(Net::HTTPSuccess)
    true
  end

  private

  def date(value)
    Time.at(value.to_s[/\d+/].to_i / 1000).utc.to_date
  end

  def call(method)
    uri = URI("#{API}/#{method}?siteUrl=#{CGI.escape(SITE)}&apikey=#{ENV.fetch("BING_WEBMASTER_API_KEY")}")
    response = Net::HTTP.get_response(uri)
    raise "Bing #{method} HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)
    JSON.parse(response.body).fetch("d", []) || []
  end

  def row(r, page:, query:)
    { date: date(r["Date"]), source: "bing", page: page, query: query,
      clicks: r["Clicks"].to_i, impressions: r["Impressions"].to_i, position: r["AvgImpressionPosition"]&.to_f&.round(2) }
  end

  def path(url)
    url.to_s.sub(%r{\Ahttps?://(www\.)?snowway\.app}, "").presence || "/"
  end
end
