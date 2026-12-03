# The admin sign-in form. One field: ADMIN_PASSWORD. Wrong passwords count toward the same 1-hour IP ban as
# basic auth (rack_attack.rb), since this path starts with /admin.
class Admin::SessionsController < ApplicationController
  layout "admin"
  after_action { response.headers["X-Robots-Tag"] = "noindex, nofollow" }
  before_action { head(:not_found) if ENV["ADMIN_PASSWORD"].to_s.length < 12 }

  def new; end

  def create
    password = ENV["ADMIN_PASSWORD"].to_s
    if ActiveSupport::SecurityUtils.secure_compare(params[:password].to_s, password)
      return_to = session.delete(:admin_return_to)
      reset_session
      session[:admin_token] = Admin::BaseController.session_token(password)
      session[:admin_at] = Time.current.to_i
      redirect_to(return_to.to_s.start_with?("/admin") ? return_to : admin_root_path)
    else
      Rack::Attack.record_failed_admin_login(request)
      flash.now[:alert] = "That password didn't match."
      render :new, status: :unauthorized
    end
  end

  def destroy
    reset_session
    redirect_to admin_login_path
  end
end
