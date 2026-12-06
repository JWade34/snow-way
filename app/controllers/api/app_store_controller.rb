# POST /api/app_store/notifications: Apple's subscription notices (set this URL in App Store Connect > App >
# App Information > App Store Server Notifications, version 2, for both production and sandbox).
# Each verified notice becomes a PostHog event on the buyer, so renewals, cancels and refunds sit next to the app's
# own upgrade events. Anything that doesn't verify is logged and ignored.
class Api::AppStoreController < ActionController::API
  def notifications
    payload = AppStoreNotice.decode(params.require(:signedPayload))
    distinct, event, props = AppStoreNotice.event_for(payload)
    PosthogServer.capture(distinct, event, props)
    head :ok
  rescue AppStoreNotice::Invalid, ActionController::ParameterMissing => e
    Rails.logger.warn "App Store notice rejected: #{e.message}"
    head :bad_request
  end
end
