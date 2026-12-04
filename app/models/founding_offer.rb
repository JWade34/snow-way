# The founding membership: a one-time payment through a Stripe Payment Link, sold before SnowWay Pro exists.
# Hidden everywhere until FOUNDING_MEMBER_URL holds the Payment Link. FOUNDING_MEMBER_PRICE (e.g. "$19") shows the
# price, so it always matches Stripe. The iPhone app shows it only on the US App Store, like the tip jar (Apple 3.1.1(a));
# the Android app never shows it (Google Play billing rules).
#
# Stripe setup (Justin): Payment Link for the price, confirmation page "Don't show confirmation page" with redirect to
# https://snowway.app/founding-member/thanks, and a webhook to https://snowway.app/webhooks/stripe for
# checkout.session.completed (signing secret in STRIPE_WEBHOOK_SECRET).
module FoundingOffer
  # client_reference_id on the Payment Link URL tells the webhook this checkout is a founding membership, not a tip.
  REFERENCE = "founding"
  PRO_SEASONS = "2027-28 and 2028-29"

  PERKS = [
    "SnowWay Pro free for the #{PRO_SEASONS} seasons when it launches in fall 2027",
    "Early access to new features as they're built: longer forecasts, smarter alerts and the best dates to book",
    "Your powder alerts and forecasts stay free either way. This keeps them that way."
  ].freeze

  module_function

  def url = ENV["FOUNDING_MEMBER_URL"].presence
  def price = ENV["FOUNDING_MEMBER_PRICE"].presence
  def enabled? = url.present?

  def checkout_url(placement: nil)
    return unless url
    ref = [ REFERENCE, placement.to_s.gsub(/[^a-z0-9_]/, "").presence ].compact.join("-")
    "#{url}#{url.include?("?") ? "&" : "?"}client_reference_id=#{ref}"
  end

  def founding?(client_reference_id) = client_reference_id.to_s.start_with?(REFERENCE)
end
