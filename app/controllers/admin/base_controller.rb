# Justin's private area. Off (404) until ADMIN_PASSWORD (12+ chars) is set; then HTTP basic auth, user "justin".
class Admin::BaseController < ApplicationController
  before_action :require_admin
  after_action { response.headers["X-Robots-Tag"] = "noindex, nofollow" }
  layout "admin"

  private

  def require_admin
    password = ENV["ADMIN_PASSWORD"].to_s
    return head(:not_found) if password.length < 12

    signed_in = authenticate_with_http_basic do |user, pass|
      ActiveSupport::SecurityUtils.secure_compare(user, "justin") & ActiveSupport::SecurityUtils.secure_compare(pass, password)
    end
    return if signed_in

    # A wrong password (not the browser's first, empty request) counts toward the 1-hour ban in rack_attack.rb.
    Rack::Attack.record_failed_admin_login(request) if request.authorization.present?
    request_http_basic_authentication("SnowWay admin")
  end
end
