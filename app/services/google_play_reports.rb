require "net/http"
require "csv"

# Reads the Android app's Google Play numbers from Play's report files in Cloud Storage (Play Console > Download
# reports > Statistics; "Copy Cloud Storage URI" gives the bucket). Play writes monthly CSVs, usually 3 to 7 days behind:
#   stats/store_performance/store_performance_app.snowway_YYYYMM_traffic_source.csv (visitors, acquisitions)
#   stats/installs/installs_app.snowway_YYYYMM_country.csv (daily user installs and uninstalls)
# Setup: PLAY_REPORTS_BUCKET (e.g. pubsite_prod_rev_0123...) on Railway, and the service account in
# PLAY_SERVICE_ACCOUNT_JSON (or the Firebase one in FCM_SERVICE_ACCOUNT_JSON) added in Play Console > Users and
# permissions with "View app information and download bulk reports". Files are UTF-16; columns are matched by name.
class GooglePlayReports
  PACKAGE = "app.snowway".freeze
  SCOPE = "https://www.googleapis.com/auth/devstorage.read_only".freeze

  def self.bucket = ENV["PLAY_REPORTS_BUCKET"].to_s.strip.delete_prefix("gs://").split("/").first.presence
  def self.key_json = ENV["PLAY_SERVICE_ACCOUNT_JSON"].presence || ENV["FCM_SERVICE_ACCOUNT_JSON"].presence
  def self.configured? = bucket.present? && key_json.present?

  # Rows for PlayStoreStat.store!, from this month's and last month's files.
  def daily_rows(today: Date.current)
    rows = Hash.new(0)
    [ today.prev_month, today ].map { _1.strftime("%Y%m") }.each do |month|
      self.class.tally_store(fetch("stats/store_performance/store_performance_#{PACKAGE}_#{month}_traffic_source.csv"), rows)
      self.class.tally_installs(fetch("stats/installs/installs_#{PACKAGE}_#{month}_country.csv"), rows)
    end
    rows.map { |(date, metric, dimension), value| { date:, metric:, dimension:, value: } }
  end

  # Store performance by traffic source: one row per date and source (and search term / UTM campaign).
  def self.tally_store(csv, rows)
    each_row(csv) do |r, date|
      { "visitors" => "store listing visitors", "acquisitions" => "store listing acquisitions" }.each do |metric, col|
        n = r[col].to_s.delete(",").to_i
        next if n.zero?
        rows[[ date, metric, "" ]] += n
        rows[[ date, metric, "source:#{r["traffic source"]}" ]] += n if r["traffic source"].present?
        rows[[ date, metric, "campaign:#{r["utm campaign"]}" ]] += n if r["utm campaign"].present? && r["utm campaign"] != "Other"
      end
    end
  end

  # Installs by country: the country file's rows add up to the day's total.
  def self.tally_installs(csv, rows)
    each_row(csv) do |r, date|
      { "installs" => "daily user installs", "uninstalls" => "daily user uninstalls" }.each do |metric, col|
        n = r[col].to_s.delete(",").to_i
        rows[[ date, metric, "" ]] += n
        rows[[ date, metric, "country:#{r["country"]}" ]] += n if n.positive? && r["country"].present?
      end
    end
  end

  def self.each_row(csv)
    return if csv.blank?
    CSV.parse(csv, headers: true, liberal_parsing: true, header_converters: ->(h) { h.to_s.strip.downcase.sub(%r{\Acountry/region\z}, "country") }).each do |r|
      date = Date.parse(r["date"].to_s) rescue next
      yield r, date
    end
  end

  # Play's files are UTF-16 with a byte order mark; fall back to UTF-8.
  def self.decode(data)
    data = data.to_s.b
    text = if data.start_with?("\xFF\xFE".b) then data.byteslice(2..).force_encoding("UTF-16LE")
    elsif data.start_with?("\xFE\xFF".b) then data.byteslice(2..).force_encoding("UTF-16BE")
    else data.force_encoding("UTF-8")
    end
    text.encode("UTF-8", invalid: :replace, undef: :replace).delete_prefix("﻿")
  end

  private

  # One file's text, or nil when Play hasn't written it (a new app, or a month with no data yet).
  def fetch(path)
    uri = URI("https://storage.googleapis.com/storage/v1/b/#{self.class.bucket}/o/#{ERB::Util.url_encode(path)}?alt=media")
    res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 60) do |http|
      http.request(Net::HTTP::Get.new(uri, "Authorization" => "Bearer #{access_token}"))
    end
    return nil if res.code == "404"
    if res.code == "403" || res.code == "401"
      raise "Google refused the report files (#{res.code}). Add #{client_email} in Play Console > Users and permissions " \
            "with View app information and download bulk reports, and check PLAY_REPORTS_BUCKET"
    end
    raise "Play report #{res.code} on #{path}" unless res.is_a?(Net::HTTPSuccess)
    self.class.decode(res.body)
  end

  def key = @key ||= JSON.parse(self.class.key_json)
  def client_email = key["client_email"]

  def access_token
    @credentials ||= Google::Auth::ServiceAccountCredentials.make_creds(json_key_io: StringIO.new(key.to_json), scope: SCOPE)
    @credentials.fetch_access_token! if @credentials.access_token.nil? || @credentials.expires_within?(60)
    @credentials.access_token
  end
end
