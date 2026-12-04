require "net/http"

# Server-side PostHog event (like the JM site's). Signups are recorded here because the browser event misses people
# with ad blockers and never sees bots that post straight to the form (12/2: PostHog showed 0 while ~80 bots got in).
# Never sends email addresses. Production only; a PostHog outage is logged and dropped.
class PosthogCaptureJob < ApplicationJob
  queue_as :default

  KEY = "phc_cxKYFUzslK5k1Ie8ULHQQSjS4SqFxKz20vfsXJmGpyn" # the public project key, same as the page snippet
  URL = URI("https://us.i.posthog.com/i/v0/e/")

  # The visitor's PostHog id from the browser cookie, so the server event joins the same person.
  def self.distinct_id_from(cookies)
    raw = cookies["ph_#{KEY}_posthog"]
    JSON.parse(raw)["distinct_id"].presence if raw.present?
  rescue JSON::ParserError, TypeError
    nil
  end

  # Merges a browser's anonymous PostHog id into a person's AnalyticsId (PostHog's server-side $identify).
  def self.identify(analytics_id, anon_id, set = {})
    return if analytics_id.blank?
    props = { "$set" => set }
    props["$anon_distinct_id"] = anon_id if anon_id.present? && anon_id != analytics_id
    perform_later("$identify", analytics_id, props)
  end

  def perform(event, distinct_id, properties = {})
    return unless Rails.env.production?

    body = { api_key: KEY, event: event, distinct_id: distinct_id, properties: properties.merge("$lib" => "snowway-server") }
    response = Net::HTTP.post(URL, body.to_json, "Content-Type" => "application/json")
    Rails.logger.warn("[posthog] #{event} not accepted: #{response.code}") unless response.is_a?(Net::HTTPSuccess)
  rescue StandardError => e
    Rails.logger.warn("[posthog] #{event} failed: #{e.class}: #{e.message}")
  end
end
