class SubscribersController < ApplicationController
  skip_forgery_protection only: [ :unsubscribe, :weekly ] # one-click unsubscribe POSTs from mail clients
  # The iPhone app's native signup (it has no page or cookie): same bot key, throttles and checks as the web form.
  skip_forgery_protection only: [ :create ], if: -> { request.headers["X-SnowWay-Native"] == "1" }

  def create
    # A bot (no page key, submitted instantly, or filled the hidden honeypot): answer like a normal signup but save
    # and send nothing. Throttles per visitor and per address live in config/initializers/rack_attack.rb.
    reason = params.dig(:subscriber, :website_url).present? ? "honeypot" : Subscriber.form_problem(params.dig(:subscriber, :key))
    if reason && request.format.json? && request.headers["X-SnowWay-Native"] == "1" && %w[no_key too_fast].include?(reason)
      return render(json: { saved: false, retry: true }, status: :conflict) # the app gets a fresh key, waits, retries
    end
    if reason
      Rails.logger.warn("[signup] blocked bot signup (#{reason}) from #{request.headers['X-Forwarded-For'].to_s.split(',').first || request.remote_ip}")
      SignupWatch.blocked!
      PosthogCaptureJob.perform_later("signup_blocked", "signup-bot", { "reason" => reason, "$process_person_profile" => false })
      @subscriber = Subscriber.new(email: params.dig(:subscriber, :email).to_s)
      @saved = true
      return respond_to do |format|
        format.turbo_stream
        format.json { render json: { saved: true } }
        format.html { redirect_back fallback_location: root_path, notice: "You're on the powder alert list." }
      end
    end

    @subscriber = Subscriber.find_or_initialize_by(email: params.dig(:subscriber, :email).to_s.strip.downcase,
                                                   resort_id: params.dig(:subscriber, :resort_id).presence)
    @magnet = params.dig(:subscriber, :magnet).presence_in(LeadMagnetsController::MAGNETS.keys)
    @form_target = params.dig(:subscriber, :form_target).presence_in(%w[alert-form]) # an alert box that also sends a PDF
    @subscriber.assign_attributes(threshold_inches: params.dig(:subscriber, :threshold_inches).presence || 6,
                                  source: (@magnet || request.referer.to_s).truncate(255),
                                  page_path: referer_path, weekly_report: true) # the form's consent text names the weekly report
    newly_created = @subscriber.new_record?
    assign_first_touch if newly_created
    # Reserved, probe and throwaway domains could be a typo, so say so instead of faking success.
    junk = !EmailPolicy.acceptable?(@subscriber.email)
    @saved = !junk && @subscriber.save
    if @saved && (newly_created || @magnet)
      @subscriber.update_columns(unsubscribed_at: nil)
      if Subscriber.welcome_allowed?
        @subscriber.update_columns(welcomed_at: Time.current)
        SubscriberMailer.welcome(@subscriber, @magnet).deliver_later
      else
        Rails.logger.warn("[signup] welcome email skipped: hourly cap reached")
        SignupWatch.welcome_capped!
      end
    end
    track_signup(newly_created, junk)
    respond_to do |format|
      format.turbo_stream
      format.json { render json: { saved: @saved, error: (@saved ? nil : "Please enter a valid email.") }, status: (@saved ? :ok : :unprocessable_entity) }
      format.html { redirect_back fallback_location: root_path, notice: @saved ? "You're on the powder alert list." : "Please enter a valid email." }
    end
  end

  def unsubscribe
    @subscriber = Subscriber.find_by(token: params[:token])
    @subscriber&.update_column(:unsubscribed_at, Time.current)
    request.post? ? head(:ok) : render(:unsubscribe)
  end

  # Opt in or out of the Thursday weekly report only. GET shows a button (so link scanners can't change it); POST applies.
  def weekly
    @subscriber = Subscriber.find_by(token: params[:token])
    if request.post? && @subscriber
      @subscriber.update_columns(weekly_report: params[:on] == "1", unsubscribed_at: (params[:on] == "1" ? nil : @subscriber.unsubscribed_at))
      @changed = true
    end
    render :weekly
  end

  private

  # Server-side signup event: counts everyone (ad blockers too) and joins the visitor's browser events. No email address.
  def track_signup(newly_created, junk)
    event = @saved ? "signup_saved" : (junk ? "signup_blocked" : "signup_invalid")
    props = { "form" => @magnet || (@subscriber.resort_id ? "resort_alert" : "storm_alert"), "page" => referer_path,
              "resort" => @subscriber.resort&.slug, "new" => newly_created, "channel" => @subscriber.channel, "platform" => @subscriber.platform }.compact
    props["reason"] = "junk_email" if junk
    props["$set"] = { "subscriber" => true, "signup_channel" => @subscriber.channel, "signup_platform" => @subscriber.platform }.compact if @saved
    anon = PosthogCaptureJob.distinct_id_from(cookies)
    PosthogCaptureJob.perform_later(event, anon || (@saved && AnalyticsId.for(@subscriber.email)) || "subscriber-#{@subscriber.id || SecureRandom.hex(4)}", props)
    PosthogCaptureJob.identify(AnalyticsId.for(@subscriber.email), anon) if @saved # works even when an ad blocker stops the browser's identify
  end

  # Where this browser first came from (saved by affiliate_tracking.js on the first visit). Stored on new rows only.
  def assign_first_touch
    t = params.dig(:subscriber, :first_touch)
    t = t.respond_to?(:permit) ? t.permit(:ref, :utm_source, :utm_medium, :utm_campaign, :landing, :standalone) : {}
    clean = ->(v) { v.to_s.strip.first(255).presence }
    host = (URI.parse(t[:ref].to_s).host rescue nil) || clean.(t[:ref])&.split("/")&.first
    app = (android_app? ? "Android app" : "iPhone app") if native_app?
    @subscriber.platform = app || (params.dig(:subscriber, :first_touch, :standalone) == "1" ? "Installed web app" : "Website")
    @subscriber.assign_attributes(referrer_host: host&.downcase&.first(255), utm_source: clean.(t[:utm_source]), utm_medium: clean.(t[:utm_medium]),
                                  utm_campaign: clean.(t[:utm_campaign]), landing_path: clean.(t[:landing])&.then { |l| l.start_with?("/") ? l : nil })
    @subscriber.channel = SignupChannel.for(referrer_host: @subscriber.referrer_host, utm_source: @subscriber.utm_source, utm_medium: @subscriber.utm_medium, app: app)
  end

  def referer_path
    uri = URI.parse(request.referer.to_s)
    uri.path.presence&.truncate(255, omission: "") if uri.host.nil? || uri.host.end_with?("snowway.app") || uri.host == request.host
  rescue URI::InvalidURIError
    nil
  end
end
