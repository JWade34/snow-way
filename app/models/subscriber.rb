# Powder alert signups. Collected now; alert emails go out once an email provider is configured.
class Subscriber < ApplicationRecord
  belongs_to :resort, optional: true

  normalizes :email, with: ->(email) { email.strip.downcase }
  validates :email, presence: true, length: { maximum: 254 }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :email, uniqueness: { scope: :resort_id }
  validates :threshold_inches, numericality: { only_integer: true, in: 1..48 }, allow_nil: true

  has_secure_token :token

  # Bot guard. Each page carries a signed key with the time it was rendered; the browser copies it into the
  # form on submit (JavaScript only). Scripts that post straight to /subscribers have no key, and real people
  # take more than a couple of seconds to type an email. Stops strangers' addresses being signed up in bulk.
  MIN_FORM_SECONDS = 2
  # Circuit breaker: at most this many welcome emails an hour, so a flood can't burn the daily email quota.
  WELCOMES_PER_HOUR = 30

  def self.form_key(at = Time.current)
    Rails.application.message_verifier(:signup_form).generate(at.to_i, expires_in: 2.days)
  end

  def self.human_form?(key) = form_problem(key).nil?

  # Why a signup looks like a bot: "no_key" (missing, forged or expired) or "too_fast". nil when it looks human.
  def self.form_problem(key)
    at = Rails.application.message_verifier(:signup_form).verified(key.to_s)
    return "no_key" unless at.is_a?(Integer)
    "too_fast" if Time.current.to_i - at < MIN_FORM_SECONDS
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    "no_key"
  end

  def self.welcome_allowed?
    where(welcomed_at: 1.hour.ago..).count < WELCOMES_PER_HOUR
  end
end
