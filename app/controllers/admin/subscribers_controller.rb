require "csv"

class Admin::SubscribersController < Admin::BaseController
  def index
    @subscribers = Subscriber.includes(:resort).order(created_at: :desc)
    respond_to do |format|
      format.html
      format.csv do
        csv = CSV.generate do |rows|
          rows << %w[email source resort threshold_inches signed_up welcomed unsubscribed channel referrer utm_source utm_medium utm_campaign landing_page signup_page platform]
          @subscribers.each do |s|
            rows << [ s.email, s.source, s.resort&.name, s.threshold_inches, s.created_at.to_date, s.welcomed_at&.to_date, s.unsubscribed_at&.to_date, s.channel, s.referrer_host, s.utm_source, s.utm_medium, s.utm_campaign, s.landing_path, s.page_path, s.platform ]
          end
        end
        send_data csv, filename: "snowway-subscribers-#{Date.current}.csv", type: "text/csv"
      end
    end
  end

  # One-time heads-up email before the first promo (HeadsUpEmail). The button asks for a typed "send" first.
  def heads_up
    return redirect_to(admin_subscribers_path, alert: "Not sent. Type send to confirm.") unless params[:confirm] == "send"
    redirect_to admin_subscribers_path, notice: "Queued #{HeadsUpEmail.deliver!} heads-up emails."
  end
end
