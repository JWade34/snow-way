require "net/http"
require "zlib"
require "csv"

# Reads the iPhone app's App Store numbers through the App Store Connect API (team key in ASC_KEY_ID,
# ASC_ISSUER_ID, ASC_PRIVATE_KEY on Railway). Uses Analytics Reports: one ongoing report request for the app, then
# Apple's daily "App Downloads Standard" and "App Store Discovery and Engagement Standard" files. Apple starts
# making these a day or two after the first request, so the first syncs find nothing.
class AppStoreConnect
  APP_ID = "6840412790".freeze
  HOST = "https://api.appstoreconnect.apple.com".freeze
  REPORTS = { downloads: "App Downloads Standard", engagement: "App Store Discovery and Engagement Standard" }.freeze

  # The .p8 key as pasted on Railway, which often turns its line breaks into spaces or "\n": keep only the base64
  # body between the BEGIN and END lines (or the whole value if those were left off) and read that.
  def self.private_key(value)
    body = value.to_s.gsub("\\n", "\n").sub(/-----BEGIN [A-Z ]+-----/, "").sub(/-----END [A-Z ]+-----/, "").gsub(/\s+/, "")
    OpenSSL::PKey.read(Base64.decode64(body))
  end

  # A non-secret description of the pasted key, for the 401 message: its type and the length of the text.
  def self.key_summary
    key = private_key(ENV["ASC_PRIVATE_KEY"])
    "#{key.class.name.demodulize} #{key.respond_to?(:group) ? key.group.curve_name : "?"} (#{ENV["ASC_PRIVATE_KEY"].to_s.strip.length} characters pasted)"
  rescue StandardError => e
    "unreadable (#{e.class})"
  end

  def self.configured? = %w[ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY].all? { |k| ENV[k].present? }

  # Rows for AppStoreStat.store!, from the daily report files Apple has made (last `instances` days).
  # Apple's daily files overlap: a day shows up again in the next day's file. Each date's numbers come from the
  # newest file that has that date, never the sum of both (summing doubled the counts until 12/10/2026).
  def daily_rows(instances: 14)
    request_id = report_request_id
    rows = {}
    REPORTS.each do |kind, name|
      report = get("/v1/analyticsReportRequests/#{request_id}/reports", "filter[name]" => name)["data"]&.first or next
      files = get("/v1/analyticsReports/#{report["id"]}/instances", "filter[granularity]" => "DAILY", "limit" => instances)["data"].to_a.map do |instance|
        tally = Hash.new(0)
        get("/v1/analyticsReportInstances/#{instance["id"]}/segments")["data"].to_a.each do |segment|
          self.class.public_send(:"tally_#{kind}", download(segment.dig("attributes", "url")), tally)
        end
        [ instance.dig("attributes", "processingDate").to_s, tally ]
      end
      rows.merge!(self.class.newest_per_date(files))
    end
    rows.map { |(date, metric, dimension), value| { date:, metric:, dimension:, value: } }
  end

  # [[processing_date, { [date, metric, dimension] => n }], ...] into one hash where each date's rows come only
  # from the newest file containing that date.
  def self.newest_per_date(files)
    newest = {}
    files.sort_by(&:first).each do |_, tally|
      tally.keys.map(&:first).uniq.each { |date| newest[date] = tally }
    end
    newest.flat_map { |date, tally| tally.select { |(d, _, _), _| d == date }.to_a }.to_h
  end

  # Apple file rows (tab separated, with a header) into { [date, metric, dimension] => count }.
  def self.tally_downloads(tsv, rows)
    each_row(tsv) do |r, date, count|
      # Only real downloads. The same file also lists auto-updates, manual updates and restores (counted as
      # first-time downloads until 12/10/2026).
      metric = { "first-time download" => "first_downloads", "redownload" => "redownloads" }[r["download type"].to_s.strip.downcase] or next
      add(rows, date, metric, count, r)
    end
  end

  def self.tally_engagement(tsv, rows)
    each_row(tsv) do |r, date, count|
      metric = { "impression" => "impressions", "page view" => "page_views" }[r["event"].to_s.downcase] or next
      add(rows, date, metric, count, r)
    end
  end

  def self.each_row(tsv)
    CSV.parse(tsv.to_s, col_sep: "\t", headers: true, liberal_parsing: true, header_converters: ->(h) { h.to_s.strip.downcase }).each do |r|
      date = Date.parse(r["date"].to_s) rescue next
      yield r, date, r["counts"].to_i
    end
  end

  def self.add(rows, date, metric, count, r)
    rows[[ date, metric, "" ]] += count
    rows[[ date, metric, "source:#{r["source type"]}" ]] += count if r["source type"].present?
    rows[[ date, metric, "campaign:#{r["campaign"]}" ]] += count if r["campaign"].present? && r["campaign"] != "-"
  end

  private

  # The app's ongoing analytics request, created once (needs an Admin key).
  def report_request_id
    existing = get("/v1/apps/#{APP_ID}/analyticsReportRequests", "filter[accessType]" => "ONGOING")["data"]&.first
    return existing["id"] if existing
    body = { data: { type: "analyticsReportRequests", attributes: { accessType: "ONGOING" },
                     relationships: { app: { data: { type: "apps", id: APP_ID } } } } }
    request(Net::HTTP::Post, "/v1/analyticsReportRequests", body: body)["data"]["id"]
  end

  def get(path, params = {}) = request(Net::HTTP::Get, path, params:)

  def request(klass, path, params: {}, body: nil)
    uri = URI("#{HOST}#{path}")
    uri.query = URI.encode_www_form(params) if params.any?
    send_with = lambda do |individual|
      req = klass.new(uri, "Authorization" => "Bearer #{token(individual:)}", "Content-Type" => "application/json")
      req.body = body.to_json if body
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 60) { |http| http.request(req) }
    end
    res = send_with.(@individual)
    # A 401 with a team-key token: the key may be an individual key (made in your own profile), which signs in
    # without the Issuer ID. Try that once and keep whichever works.
    if res.code == "401" && @individual.nil?
      retry_res = send_with.(true)
      if retry_res.is_a?(Net::HTTPSuccess) || retry_res.code != "401"
        @individual = true
        res = retry_res
      else
        @individual = false
      end
    end
    if res.code == "401"
      raise "Apple rejected the key (401). The site is sending Key ID #{ENV["ASC_KEY_ID"].to_s.strip.inspect} and Issuer ID " \
            "#{ENV["ASC_ISSUER_ID"].to_s.strip.inspect}, signed with a key that reads as #{self.class.key_summary}. All three must belong to " \
            "one active key. Tried both team-key and individual-key sign-in"
    end
    raise "App Store Connect #{res.code} on #{path}: #{res.body.to_s.truncate(300)}" unless res.is_a?(Net::HTTPSuccess)
    JSON.parse(res.body.presence || "{}")
  end

  def download(url)
    return "" if url.blank?
    res = Net::HTTP.get_response(URI(url))
    raise "App Store report download #{res.code}" unless res.is_a?(Net::HTTPSuccess)
    data = res.body
    data.byteslice(0, 2) == "\x1F\x8B".b ? Zlib::GzipReader.new(StringIO.new(data)).read : data
  end

  # Team keys sign in with the Issuer ID; individual keys use sub "user" instead.
  def token(individual: false)
    key = self.class.private_key(ENV["ASC_PRIVATE_KEY"])
    now = Time.current.to_i
    claims = { iat: now - 30, exp: now + 15.minutes.to_i, aud: "appstoreconnect-v1" } # plain integers: Apple rejects a quoted exp
    claims = individual ? claims.merge(sub: "user") : claims.merge(iss: ENV["ASC_ISSUER_ID"].to_s.strip)
    JWT.encode(claims, key, "ES256", { kid: ENV["ASC_KEY_ID"].to_s.strip, typ: "JWT" })
  end
end
