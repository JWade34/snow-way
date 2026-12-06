# Server-side events to the same PostHog project as the app and website (the public project key; capture only).
# Used for things that happen away from the phone, like Apple's subscription notices.
module PosthogServer
  KEY = "phc_cxKYFUzslK5k1Ie8ULHQQSjS4SqFxKz20vfsXJmGpyn".freeze
  URL = URI("https://us.i.posthog.com/i/v0/e/").freeze

  def self.capture(distinct_id, event, properties = {})
    return if Rails.env.test? || distinct_id.blank?
    body = { api_key: KEY, event: event, distinct_id: distinct_id, properties: properties.merge("$lib" => "snowway-server"),
             timestamp: Time.current.iso8601 }.to_json
    Net::HTTP.post(URL, body, "Content-Type" => "application/json")
  rescue StandardError => e
    Rails.logger.warn "PostHog capture failed: #{e.message}"
  end
end
