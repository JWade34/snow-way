# Founding members: people who buy "Plus founding lifetime" in the iPhone or Android app ($39.99 US, one time, Plus
# for good). Changed 12/10/2026 from a separate $19 Stripe payment on the website, which promised a future "Pro" and
# couldn't unlock anything in the app. One founding offer now, sold by Apple and Google, unlocked right away.
# The Stripe webhook below still records any old founding checkout (none were ever sold).
module FoundingOffer
  PRICE = "$39.99" # US App Store and Google Play price, checked 2026-12-09/10 (see pages/plus.html.erb)
  REFERENCE = "founding" # client_reference_id prefix the Stripe webhook recognizes

  PERKS = [
    "SnowWay Plus for good: one payment, no subscription, nothing to renew",
    "Powder alerts for every resort you follow, with your own inches for each one",
    "The 5 AM alert when snow piled up overnight, 14 days hour by hour, and every ski day kept",
    "You help keep the forecasts, rankings and crews free for everyone"
  ].freeze

  module_function

  def enabled? = true
  def price = PRICE
  def founding?(client_reference_id) = client_reference_id.to_s.start_with?(REFERENCE)
end
