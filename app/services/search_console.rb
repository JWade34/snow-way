require "google/apis/searchconsole_v1"
require "googleauth"
require "stringio"

# Pulls daily Google Search Console performance for snowway.app (a domain property).
# Auth: ENV["GSC_SERVICE_ACCOUNT_JSON"], the same service account the McKelvey Hub uses
# (mckelvey-hub-gsc@...), added as a user on the snowway.app property.
class SearchConsole
  SITE = "sc-domain:snowway.app".freeze
  BASE = "https://snowway.app".freeze

  def self.configured?
    ENV["GSC_SERVICE_ACCOUNT_JSON"].present?
  end

  def initialize
    @service = Google::Apis::SearchconsoleV1::SearchConsoleService.new
    @service.authorization = Google::Auth::ServiceAccountCredentials.make_creds(
      json_key_io: StringIO.new(ENV.fetch("GSC_SERVICE_ACCOUNT_JSON")),
      scope: "https://www.googleapis.com/auth/webmasters.readonly"
    )
  end

  SITEMAP = "#{BASE}/sitemap.xml".freeze
  REMOVED_SITEMAP = "#{BASE}/sitemap-removed.xml".freeze

  # Resubmits the sitemap so Google rereads it (and its lastmod dates). Needs the full webmasters scope and the
  # service account as a Full user (not Restricted) on the property. Google has no API for "Request indexing".
  def self.submit_sitemap(url = SITEMAP)
    writer.submit_sitemap(SITE, url)
    true
  end

  def self.delete_sitemap(url)
    writer.delete_sitemap(SITE, url)
    true
  end

  def self.writer
    service = Google::Apis::SearchconsoleV1::SearchConsoleService.new
    service.authorization = Google::Auth::ServiceAccountCredentials.make_creds(
      json_key_io: StringIO.new(ENV.fetch("GSC_SERVICE_ACCOUNT_JSON")), scope: "https://www.googleapis.com/auth/webmasters"
    )
    service
  end
  private_class_method :writer

  # What Google holds for one page (URL Inspection API). Read only: it can't request indexing.
  def inspect_path(path)
    request = Google::Apis::SearchconsoleV1::InspectUrlIndexRequest.new(inspection_url: "#{BASE}#{path}", site_url: SITE)
    status = @service.inspect_url_index(request).inspection_result&.index_status_result
    { verdict: status&.verdict, coverage_state: status&.coverage_state, indexing_state: status&.indexing_state,
      last_crawled_at: status&.last_crawl_time.presence && Time.zone.parse(status.last_crawl_time.to_s) }
  end

  # Rows for SearchStat.store!: page totals plus page + query rows for each day in range.
  def daily_rows(range)
    rows = fetch(range, %w[date page]).map { |r| row(r, query: "") }
    rows + fetch(range, %w[date page query]).map { |r| row(r, query: r.keys[2].to_s.truncate(255, omission: "")) }
  end

  private

  def fetch(range, dimensions)
    rows = []
    start_row = 0
    loop do
      request = Google::Apis::SearchconsoleV1::SearchAnalyticsQueryRequest.new(
        start_date: range.first.iso8601, end_date: range.last.iso8601, dimensions: dimensions,
        row_limit: 25_000, start_row: start_row, data_state: "all"
      )
      batch = @service.query_searchanalytic(SITE, request).rows || []
      rows.concat(batch)
      break if batch.size < 25_000
      start_row += 25_000
    end
    rows
  end

  def row(r, query:)
    { date: Date.parse(r.keys[0]), source: "google", page: path(r.keys[1]), query: query,
      clicks: r.clicks.to_i, impressions: r.impressions.to_i, position: r.position&.round(2) }
  end

  def path(url)
    url.to_s.sub(%r{\Ahttps?://(www\.)?snowway\.app}, "").presence || "/"
  end
end
