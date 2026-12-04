# Stripe webhook (Stripe dashboard > Developers > Webhooks > https://snowway.app/webhooks/stripe, event
# checkout.session.completed). Verifies Stripe's signature (secret in STRIPE_WEBHOOK_SECRET) and records founding
# memberships. Tips go through Stripe too; they carry no "founding" client_reference_id and are ignored here.
class Webhooks::StripeController < ActionController::API
  TOLERANCE = 5.minutes

  def create
    return head(:unauthorized) unless verified?
    payload = JSON.parse(request.raw_post)
    return head(:ok) unless payload["type"] == "checkout.session.completed"
    session = payload.dig("data", "object") || {}
    return head(:ok) unless FoundingOffer.founding?(session["client_reference_id"]) && session["payment_status"] == "paid"
    email = (session.dig("customer_details", "email") || session["customer_email"]).to_s.strip.downcase
    return head(:ok) if email.blank?

    member = FoundingMember.find_or_create_by!(stripe_session_id: session["id"]) do |m|
      m.email, m.amount_cents, m.currency = email, session["amount_total"], session["currency"]
      m.paid_at = Time.zone.at(payload["created"].to_i)
    end
    if member.previously_new_record?
      PosthogCaptureJob.perform_later("founding_member_paid", AnalyticsId.for(email),
        { "amount_cents" => member.amount_cents, "currency" => member.currency, "placement" => session["client_reference_id"].to_s.delete_prefix("founding-") })
    end
    head :ok
  rescue JSON::ParserError
    head :bad_request
  end

  private

  # Stripe-Signature: "t=<unix>,v1=<hex HMAC-SHA256 of "t.body">" (one or more v1 values).
  def verified?
    secret = ENV["STRIPE_WEBHOOK_SECRET"].to_s
    parts = request.headers["Stripe-Signature"].to_s.split(",").map { |p| p.split("=", 2) }
    stamp = parts.find { |k, _| k == "t" }&.last
    sigs = parts.select { |k, _| k == "v1" }.map(&:last)
    return false if secret.blank? || stamp.blank? || sigs.empty?
    return false if (Time.current.to_i - stamp.to_i).abs > TOLERANCE
    expected = OpenSSL::HMAC.hexdigest("SHA256", secret, "#{stamp}.#{request.raw_post}")
    sigs.any? { |s| ActiveSupport::SecurityUtils.secure_compare(s, expected) }
  end
end
