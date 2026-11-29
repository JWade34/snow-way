require "googleauth"

# Sends powder alerts to the Snow Way Android app through Firebase Cloud Messaging (HTTP v1 API).
# Off until Railway has FCM_SERVICE_ACCOUNT_JSON: the Firebase service account key file's text
# (Firebase console > Project settings > Service accounts > Generate new private key).
# The Android app (MainActivity) sets up the notification channels these pushes use.
module Fcm
  SCOPE = "https://www.googleapis.com/auth/firebase.messaging"
  Result = Data.define(:ok, :gone)

  # Android notification channels (people can mute each one in Android settings).
  CHANNELS = { "weekly" => "weekly", "deal" => "deals" }.freeze

  module_function

  def enabled? = ENV["FCM_SERVICE_ACCOUNT_JSON"].present?

  # Same arguments as Apns.deliver. Android has no subtitle line, so the subtitle leads the body.
  # level "time-sensitive" sends at high priority (big storms). The picture shows when the notification is expanded.
  def deliver(token:, title:, body:, url:, tag:, subtitle: nil, level: nil, image: nil, stay_url: nil, **)
    android = {
      priority: level == "time-sensitive" ? "HIGH" : "NORMAL",
      ttl: "43200s", # 12 hours, like the iPhone pushes
      collapse_key: tag,
      notification: {
        channel_id: CHANNELS[tag] || "powder",
        tag: tag, # a newer alert for the same resort replaces the old one
        icon: "ic_stat_snowway",
        color: "#22D3EE",
        image: image,
        notification_priority: level == "time-sensitive" ? "PRIORITY_HIGH" : (level == "passive" ? "PRIORITY_LOW" : "PRIORITY_DEFAULT")
      }.compact
    }
    message = {
      token: token,
      notification: { title: title, body: [ subtitle, body ].compact_blank.join(" · ") },
      data: { url: url, stay_url: stay_url }.compact.transform_values(&:to_s),
      android: android
    }
    response = post(message)
    return Result.new(ok: false, gone: false) unless response
    ok = response.is_a?(Net::HTTPSuccess)
    Result.new(ok: ok, gone: !ok && gone?(response))
  end

  # The app was uninstalled or the token is stale (UNREGISTERED), or it belongs to another Firebase project.
  def gone?(response)
    return true if response.code == "404"
    codes = Array(JSON.parse(response.body.to_s).dig("error", "details")).filter_map { |d| d["errorCode"] }
    codes.intersect?(%w[UNREGISTERED SENDER_ID_MISMATCH])
  rescue JSON::ParserError
    false
  end

  def post(message)
    uri = URI("https://fcm.googleapis.com/v1/projects/#{project_id}/messages:send")
    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
      req = Net::HTTP::Post.new(uri, "Content-Type" => "application/json", "Authorization" => "Bearer #{access_token}")
      req.body = { message: message }.to_json
      http.request(req)
    end
  end

  def project_id = key.fetch("project_id")

  def key = @key ||= JSON.parse(ENV.fetch("FCM_SERVICE_ACCOUNT_JSON"))

  # Google OAuth token for the service account, reused until a minute before it expires (about an hour).
  def access_token
    @credentials ||= Google::Auth::ServiceAccountCredentials.make_creds(json_key_io: StringIO.new(key.to_json), scope: SCOPE)
    @credentials.fetch_access_token! if @credentials.access_token.nil? || @credentials.expires_within?(60)
    @credentials.access_token
  end
end
