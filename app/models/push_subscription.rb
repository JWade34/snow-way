# A browser or installed app that asked for powder alerts as phone notifications (Web Push).
# Holds no personal data: just the push service address the browser gave us and the alert settings.
class PushSubscription < ApplicationRecord
  belongs_to :resort, optional: true
  belongs_to :crew, optional: true

  MAX_FAILURES = 5 # temporary push service errors in a row before we stop trying

  PLATFORMS = %w[web ios android].freeze
  APNS_EXTRAS = %i[subtitle category level relevance image stay_url].freeze

  # Devices that opted in to gear deal notifications (one row per device, whichever resort it follows).
  scope :deal_devices, -> { where(deals: true).select("MIN(id) AS id, endpoint").group(:endpoint) }

  validates :platform, inclusion: { in: PLATFORMS }
  validates :endpoint, presence: true, length: { maximum: 1000 }, uniqueness: { scope: [ :resort_id, :crew_id ] }
  validates :endpoint, format: { with: %r{\Ahttps://} }, if: :web?
  validates :endpoint, format: { with: /\A\h{64,200}\z/ }, if: :ios? # APNs device token, hex
  validates :endpoint, format: { with: /\A[\w:-]{100,400}\z/ }, if: :android? # Firebase registration token
  validates :p256dh, :auth, presence: true, length: { maximum: 200 }, if: :web?
  validates :threshold_inches, numericality: { only_integer: true, in: 1..48 }, allow_nil: true

  def self.vapid_public_key = ENV["VAPID_PUBLIC_KEY"].presence
  def self.web_enabled? = vapid_public_key.present? && ENV["VAPID_PRIVATE_KEY"].present?
  def self.enabled? = web_enabled? || Apns.enabled? || Fcm.enabled?

  # Whether this server can send to that kind of device.
  def self.platform_enabled?(platform) = { "ios" => Apns.enabled?, "android" => Fcm.enabled? }.fetch(platform) { web_enabled? }

  # Drops utm_ tags from a link, keeping any other query and the #section.
  def self.without_tracking(url)
    uri = URI.parse(url.to_s)
    return url unless uri.query
    kept = URI.decode_www_form(uri.query).reject { |key, _| key.start_with?("utm_") }
    uri.query = kept.empty? ? nil : URI.encode_www_form(kept)
    uri.to_s
  rescue URI::InvalidURIError, ArgumentError
    url
  end

  def web? = platform == "web"
  def ios? = platform == "ios"
  def android? = platform == "android"

  # Sends one notification. Returns true when delivered. Forgets subscriptions the push service says are gone.
  # extras are phone-app touches (subtitle, buttons, Focus level, picture). Browsers ignore them.
  def deliver(title:, body:, url:, tag: "powder", **extras)
    # The iPhone app logs every tap itself (push_opened), and opens its native screens only for plain links, so a
    # crew alert's ?utm_ tags sent it to the web crew page instead. iPhone links go out without them.
    return deliver_native(Apns, title:, body:, url: self.class.without_tracking(url), tag:, **extras) if ios?
    return deliver_native(Fcm, title:, body:, url:, tag:, **extras) if android?
    return false unless self.class.web_enabled?
    WebPush.payload_send(message: { title:, body:, url:, tag: }.to_json, endpoint:, p256dh:, auth:,
                         vapid: { subject: "https://snowway.app/privacy", public_key: self.class.vapid_public_key, private_key: ENV["VAPID_PRIVATE_KEY"] },
                         ttl: 12.hours.to_i, urgency: "normal")
    update_column(:failures, 0) if failures.positive?
    true
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription, WebPush::Unauthorized
    self.class.where(endpoint:).destroy_all # the browser dropped it, for every resort it followed
    false
  rescue WebPush::Error, Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED => e
    Rails.logger.warn("[push] #{e.class} for subscription #{id}")
    failures + 1 >= MAX_FAILURES ? destroy : update_column(:failures, failures + 1)
    false
  end

  private

  # service is Apns (iPhone app) or Fcm (Android app).
  def deliver_native(service, title:, body:, url:, tag:, **extras)
    return false unless service.enabled?
    result = service.deliver(token: endpoint, title:, body:, url:, tag:, **extras.slice(*APNS_EXTRAS))
    if result.gone
      self.class.where(endpoint:).destroy_all
    elsif result.ok
      update_column(:failures, 0) if failures.positive?
      AppNotification.record(endpoint:, title:, body:, url:, tag:)
    else
      failures + 1 >= MAX_FAILURES ? destroy : update_column(:failures, failures + 1)
    end
    result.ok
  rescue StandardError => e
    Rails.logger.warn("[#{service.name.downcase}] #{e.class} for subscription #{id}")
    false
  end
end
