# Resend webhook (Resend dashboard > Webhooks > https://snowway.app/webhooks/resend). Verifies Resend's signature
# (Svix, secret in RESEND_WEBHOOK_SECRET), stores the event, and sends it to PostHog under the recipient's
# AnalyticsId so it joins their signup and visits. The address itself never leaves SnowWay.
class Webhooks::ResendController < ActionController::API
  TOLERANCE = 5.minutes

  def create
    return head(:unauthorized) unless verified?
    payload = JSON.parse(request.raw_post)
    type = payload["type"].to_s # "email.delivered", "email.opened", ...
    return head(:ok) unless type.start_with?("email.")
    data = payload["data"] || {}
    address = Array(data["to"]).first.to_s.strip.downcase
    subscriber = Subscriber.where(email: address).order(:created_at).first
    member = subscriber ? nil : CrewMember.where(email: address).order(:created_at).first
    return head(:ok) unless subscriber || member # only our own subscribers and crew members

    event = type.delete_prefix("email.")
    kind = EmailEvent.kind_for(data["subject"])
    at = (Time.zone.parse(payload["created_at"].to_s) rescue nil) || Time.current
    link = data.dig("click", "link")
    EmailEvent.create!(resend_id: data["email_id"], event: event, kind: kind, subscriber_id: subscriber&.id, crew_member_id: member&.id,
                       link: link.to_s.truncate(500).presence, occurred_at: at)
    PosthogCaptureJob.perform_later("email_#{event}", AnalyticsId.for(address), { "email_kind" => kind, "email_id" => data["email_id"], "link" => link }.compact)
    head :ok
  rescue JSON::ParserError
    head :bad_request
  end

  private

  # Svix signing: base64 HMAC-SHA256 of "id.timestamp.body" with the decoded whsec_ secret.
  def verified?
    secret = ENV["RESEND_WEBHOOK_SECRET"].to_s
    id, stamp, sigs = request.headers["svix-id"], request.headers["svix-timestamp"], request.headers["svix-signature"]
    return false if secret.blank? || id.blank? || stamp.blank? || sigs.blank?
    return false if (Time.current.to_i - stamp.to_i).abs > TOLERANCE
    key = Base64.decode64(secret.delete_prefix("whsec_"))
    expected = Base64.strict_encode64(OpenSSL::HMAC.digest("SHA256", key, "#{id}.#{stamp}.#{request.raw_post}"))
    sigs.split(" ").any? { |s| ActiveSupport::SecurityUtils.secure_compare(s.split(",", 2).last.to_s, expected) }
  end
end
