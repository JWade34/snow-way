# Justin's private area. Off (404) until ADMIN_PASSWORD (12+ chars) is set. Browsers sign in on /admin/login (a
# normal password form: Chrome sometimes never shows the HTTP basic auth box, 12/3). Scripts can still use
# HTTP basic auth, user "justin". Changing ADMIN_PASSWORD signs every browser out.
class Admin::BaseController < ApplicationController
  before_action :require_admin
  after_action { response.headers["X-Robots-Tag"] = "noindex, nofollow" }
  layout "admin"

  SESSION_LENGTH = 30.days

  def self.session_token(password) = OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "admin:#{password}")

  private

  def require_admin
    password = ENV["ADMIN_PASSWORD"].to_s
    return head(:not_found) if password.length < 12
    return if signed_in_session?(password)

    signed_in = authenticate_with_http_basic do |user, pass|
      ActiveSupport::SecurityUtils.secure_compare(user, "justin") & ActiveSupport::SecurityUtils.secure_compare(pass, password)
    end
    return if signed_in

    # A wrong password (not the browser's first, empty request) counts toward the 1-hour ban in rack_attack.rb.
    Rack::Attack.record_failed_admin_login(request) if request.authorization.present?
    if request.authorization.blank? && request.format.html? && request.get?
      session[:admin_return_to] = request.fullpath
      redirect_to admin_login_path
    else
      request_http_basic_authentication("SnowWay admin")
    end
  end

  def signed_in_session?(password)
    token, at = session[:admin_token], session[:admin_at].to_i
    token.present? && at > SESSION_LENGTH.ago.to_i &&
      ActiveSupport::SecurityUtils.secure_compare(token, self.class.session_token(password))
  end
end
