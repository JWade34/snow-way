# What counts as a real, deliverable address for the signup form. Same rules as the JM site (mckelvey-hub
# EmailPolicy): stricter format than URI::MailTo, and no reserved, one-letter probe or throwaway domains.
module EmailPolicy
  MAX_LENGTH = 254
  FORMAT = /\A[a-z0-9](?:[a-z0-9._%+'-]{0,62}[a-z0-9_%+-])?@(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,24}\z/i
  RESERVED_DOMAINS = %w[example.com example.org example.net e.com b.com t.com test.com localhost].freeze
  RESERVED_TLDS = %w[test example invalid localhost local].freeze
  # Throwaway inboxes, matched on any label so every mailinator.* / guerrillamail.* variant counts.
  DISPOSABLE_NAMES = %w[
    mailinator guerrillamail guerrillamailblock sharklasers grr yopmail
    10minutemail 10minemail tempmail temp-mail tempmailo tempr throwawaymail
    trashmail fakeinbox getnada maildrop dispostable mailnesia
    mintemail mohmal emailondeck spamgourmet discard spam4 burnermail
    moblha playfine
  ].freeze

  module_function

  def normalize(email) = email.to_s.strip.downcase

  def acceptable?(email)
    email = normalize(email)
    return false if email.length > MAX_LENGTH || email.include?("..") || !FORMAT.match?(email)
    domain = email.split("@", 2).last
    labels = domain.split(".")
    RESERVED_DOMAINS.none? { |r| domain == r || domain.end_with?(".#{r}") } &&
      !RESERVED_TLDS.include?(labels.last) && labels.none? { |l| DISPOSABLE_NAMES.include?(l) }
  end
end
