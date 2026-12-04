class ApplicationController < ActionController::Base
  before_action :redirect_www
  after_action :track_ai_referral
  helper_method :native_app?, :android_app?, :native_push?

  # The SnowWay phone apps (iPhone and Android) add "SnowWayApp" to their user agent (mobile/capacitor.config.json).
  # Pages are never publicly cached (Cache-Control: private), so app-only markup can't leak to the website.
  def native_app?
    request.user_agent.to_s.include?("SnowWayApp")
  end

  # The Android app: same layout, minus iPhone-only features (Siri, widgets, Live Activities).
  # Where a crew member or signup came from: "iPhone app", "Android app" or "Website".
  def client_platform = native_app? ? (android_app? ? "Android app" : "iPhone app") : "Website"

  def android_app?
    native_app? && request.user_agent.to_s.include?("SnowWayApp/1.0 (Android)")
  end

  # The phone app can get native notifications: Apple push on iPhone, Firebase on Android.
  def native_push?
    native_app? && (android_app? ? Fcm.enabled? : Apns.enabled?)
  end

  private

  def track_ai_referral
    return unless request.get? && response.successful? && request.format.html?
    source = AiReferral.source_for(request.referer, params[:utm_source]) or return
    AiReferral.track(source: source, path: request.path)
  rescue StandardError => e
    Rails.logger.warn("AI referral tracking failed: #{e.message}")
  end

  def redirect_www
    if request.host == "www.snowway.app"
      redirect_to "https://snowway.app#{request.fullpath}", status: :moved_permanently, allow_other_host: true
    end
  end
end
