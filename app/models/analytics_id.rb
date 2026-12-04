# One anonymous PostHog id per email address: "sw-" plus a keyed hash of the address. The browser identifies with it
# at signup (website and apps), and Resend email events use it too, so one PostHog profile holds a person's signup,
# emails and visits. PostHog never gets the address itself, and the id can't be turned back into it without the
# server secret. Justin chose to link email and analytics this way on 2026-12-04 (privacy page updated the same day).
module AnalyticsId
  module_function

  def for(email)
    return if email.blank?
    "sw-" + OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "posthog:#{email.to_s.strip.downcase}")[0, 24]
  end
end
