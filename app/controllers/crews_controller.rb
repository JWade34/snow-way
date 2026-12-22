# Ski crews: one link for the group chat. Friends add their pass and see where they can all ski, ranked by snow.
# No accounts. Each member is remembered by a signed cookie on their own device.
class CrewsController < ApplicationController
  include CrewCookies
  skip_forgery_protection only: :unsubscribe # one-click unsubscribe POSTs from mail clients
  # The iPhone app's native "Start a crew" (no page or cookie to carry a form token). It gets back a one-time claim
  # link that its web view opens, so the crew is remembered on the phone exactly like a crew made on the website.
  skip_forgery_protection only: [ :create, :rsvp, :leave, :rename, :email, :home, :ski_day ], if: -> { request.headers["X-SnowWay-Native"] == "1" }
  before_action :find_crew, only: [ :show, :join, :leave, :rename, :rsvp, :home, :claim, :email, :get_app, :ski_day ]
  before_action :resort_names, only: [ :new, :show ]

  # The app's Crew tab: every crew you're in on this device, newest first. None yet: start one.
  def index
    @crews = my_crews
    return unless @crews.empty?
    flash.keep(:find_alert)
    redirect_to new_crew_path
  end

  # "Got a crew invite?": a pasted crew link (or its 8-letter code) opens that crew, with "tap your name" first,
  # so someone who joined in Safari or on another phone links this device to the same spot.
  # A copied "Get the app" link carries a claim key for the friend's own spot, so the app opens as them.
  def find
    token = params[:link].to_s[%r{crew/([a-z0-9]{8})}i, 1] || params[:link].to_s.strip[/\A[a-z0-9]{8}\z/i]
    crew = token && Crew.find_by(token: token.downcase)
    key = params[:link].to_s[%r{crew/[a-z0-9]{8}/claim\?key=([^\s&]+)}i, 1]
    return redirect_to crew_claim_path(crew.token, key: CGI.unescape(key)) if crew && key
    return redirect_to crew_page_path(crew.token, find: 1) if crew
    flash[:find_alert] = "That doesn't look like a crew link. It looks like snowway.app/crew/ and 8 letters."
    redirect_to my_crews_path
  end

  # From a resort page (?resort=telluride) the crew starts as that mountain's crew, name prefilled.
  def new
    @resort = Resort.find_by(slug: params[:resort])
  end

  def create
    home = chosen_resort
    name = params[:name].to_s.strip.truncate(40, omission: "").presence || home&.name || "Ski"
    idem = params[:idem].to_s[/\A[\w-]{8,64}\z/] && "idem:crew:#{params[:idem]}"
    if idem && (made = Rails.cache.read(idem)) && (recent = Crew.find_by(token: made)) && request.format.json?
      return render(json: native_crew(recent, recent.creator))
    end
    # A double tap or a retry on a bad connection: the crew this phone just made, not a copy.
    if (recent = my_crews.find { |c| c.name == name && c.created_at > 2.minutes.ago }) && (me = crew_member_for(recent))
      return render(json: native_crew(recent, me)) if request.format.json?
      return redirect_to(crew_page_path(recent.token, created: 1))
    end
    # Already in a crew with this name on this device: ask before making a second one (people were ending up with
    # copies). Only your own crews: other people's crews stay private, so a stranger's "Lost Valley" is never shown.
    if !request.format.json? && params[:same_name].blank? && (@existing = my_crews.find { |c| c.name.casecmp?(name) })
      @fields = request.request_parameters.except("authenticity_token")
      return render(:same_name)
    end
    dates = trip_dates
    # A resort and dates make the crew's trip; a resort alone is the crew's home mountain.
    crew = Crew.new(name: name, home_resort: (home unless dates))
    member = crew.members.build(member_token: SecureRandom.hex(16), name: clean_name, pass: clean_pass, platform: client_platform)
    if crew.save
      if home && dates
        trip = crew.trips.create(resort: home, starts_on: dates.first, ends_on: dates.last, created_by: member)
        trip.rsvps.create(crew_member: member, status: "in") if trip.persisted?
      end
      remember(crew, member)
      Rails.cache.write(idem, crew.token, expires_in: 10.minutes) if idem
      track_crew("crew_created", crew, member)
      return render(json: native_crew(crew, member)) if request.format.json?
      redirect_to crew_page_path(crew.token, created: 1)
    elsif request.format.json?
      render json: { error: "Give your crew a name." }, status: :unprocessable_entity
    else
      redirect_to new_crew_path, alert: "Give your crew a name."
    end
  end

  def show
    @me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    @ranking = @crew.ranking
    @lead = @crew.lead
    return render(json: native_crew_page) if request.format.json? # the iPhone app's native crew screen
    @top = @lead&.first
    @lead_days = @lead && @lead[0].snow_forecasts.where(forecast_date: Resort.forecast_window(days: 7)).order(:forecast_date).pluck(:snowfall_inches).map(&:to_f)
    @next_trip = @crew.next_trip # the trip leads the page for everyone: the invite names it
    @inviter = @crew.members.find_by(id: params[:from]) unless @me # invite links carry ?from=<member id>
    # A friend opening an invite: counted on the server (ad blockers can't hide it), then the page joins them
    # right away from its script (crew_autojoin_controller.js), so tapping "Get the app" can't lose the crew.
    # Link-preview fetchers (iMessage, Slack) never run the script, so they never become members.
    if @inviter && !@me && !params[:find] && !bot_request?
      @crew.increment!(:invite_opens)
      PosthogCaptureJob.perform_later("crew_invite_opened", PosthogCaptureJob.distinct_id_from(cookies) || "crew-#{@crew.id}-visitor",
        { "crew_id" => @crew.id, "crew_size" => @crew.members.size, "platform" => client_platform })
      @auto_join = @crew.members.size < Crew::MAX_MEMBERS
    end
  end

  # "Get it" on the crew page: counted here, then on to the App Store. The button copies this person's own
  # crew link first, and the app picks it up after it installs.
  def get_app
    @crew.increment!(:app_taps) unless bot_request?
    me = crew_member_for(@crew)
    track_crew("crew_get_app", @crew, me) if me
    redirect_to (AppLinks.app_store_url("web-crew", page: :crews) || get_app_url), allow_other_host: true
  end

  # Joining from a second device or browser (the app and Safari keep separate cookies) shouldn't add you twice:
  # tapping your name, or typing a name already in the crew, links this device to that spot instead.
  def join
    @me = join_crew(@crew, from: @crew.members.find_by(id: params[:from]))
    redirect_to crew_page_path(@crew.token)
  end

  # "Open in the SnowWay app" from Safari: a signed, short-lived key for your own spot, so the app (opened by the
  # universal link) remembers you exactly, creator powers included. Expired or wrong keys just open the crew page.
  def claim
    id = Rails.application.message_verifier(:crew_claim).verified(params[:key].to_s, purpose: @crew.token)
    member = id && @crew.members.find_by(id: id)
    remember(@crew, member) if member
    redirect_to crew_page_path(@crew.token)
  end

  # Removes you from the crew on this device (for a duplicate spot, or to drop out).
  def leave
    @crew.members.find_by(member_token: cookies.signed[cookie_key])&.destroy
    cookies.delete(cookie_key)
    return render(json: { ok: true }) if request.format.json?
    redirect_to crew_page_path(@crew.token)
  end

  # Optional email for trip and crew updates, asked on the crew page after joining.
  def email
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    address = params[:email].to_s.strip.downcase
    return(request.format.json? ? head(:forbidden) : redirect_to(crew_page_path(@crew.token, anchor: "crew-email"))) unless me
    if address.match?(URI::MailTo::EMAIL_REGEXP) && EmailPolicy.acceptable?(address) &&
       me.update(email: address, email_token: me.email_token || SecureRandom.alphanumeric(24), email_opted_at: Time.current, email_unsubscribed_at: nil)
      flash[:crew_email] = AnalyticsId.for(address) # the crew page identifies this browser with it (no address in PostHog)
      PosthogCaptureJob.identify(AnalyticsId.for(address), PosthogCaptureJob.distinct_id_from(cookies))
      track_crew("crew_email_added", @crew, me)
      return render(json: { ok: true }) if request.format.json?
      redirect_to crew_page_path(@crew.token, anchor: "crew-email"), notice: "Got it. We'll email you trip updates for this crew."
    else
      return render(json: { ok: false, error: "That email didn't work. Check it and try again." }, status: :unprocessable_entity) if request.format.json?
      redirect_to crew_page_path(@crew.token, anchor: "crew-email"), alert: "That email didn't work. Check it and try again."
    end
  end

  # One-click unsubscribe from crew and trip emails (GET shows a button so link scanners can't do it; POST applies).
  def unsubscribe
    @member = CrewMember.find_by(email_token: params[:email_token])
    @member&.update_column(:email_unsubscribed_at, Time.current) if request.post?
    render :unsubscribe
  end

  # "Who's in?" for the crew's snowiest resort this week. Members answer only for themselves.
  def rsvp
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    resort = Resort.find_by(id: params[:resort_id])
    answer = params[:rsvp].presence_in(CrewMember::RSVPS.keys)
    me.update(rsvp: answer, rsvp_resort_id: resort.id, rsvp_at: Time.current) if me && resort && answer
    return render(json: { ok: me.present? }) if request.format.json?
    redirect_to crew_page_path(@crew.token, anchor: "whos-in")
  end

  # The app shares a finished ski day's totals with the crew (sent again later to refresh who you rode with).
  # Answers with the crew members who skied the same resort the same day at overlapping times.
  def ski_day
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    return render(json: { ok: false }, status: :forbidden) unless me
    day = CrewSkiDay.record(me, params)
    return render(json: { ok: false, error: day.errors.full_messages.first }, status: :unprocessable_entity) unless day.persisted? && day.errors.empty?
    track_crew("crew_ski_day", @crew, me) if day.previously_new_record?
    render json: { ok: true, rode_with: day.rode_with.map(&:display_name) }
  end

  def rename
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    name = params[:name].to_s.strip.gsub(/[<>]/, "").truncate(40, omission: "")
    ok = me && me == @crew.creator && name.present? && @crew.update(name: name)
    return render(json: { ok: !!ok, name: @crew.name }, status: ok ? :ok : :unprocessable_entity) if request.format.json?
    redirect_to crew_page_path(@crew.token)
  end

  # The crew's creator picks, changes or removes the home mountain.
  def home
    me = @crew.members.find_by(member_token: cookies.signed[cookie_key])
    if me && me == @crew.creator
      typed = params[:resort_name].to_s.strip
      resort = chosen_resort
      if params[:remove].blank? && resort.nil? && typed.present?
        return render(json: { ok: false, error: "Pick a resort from the list." }, status: :unprocessable_entity) if request.format.json?
        return redirect_to crew_page_path(@crew.token, settings: 1), alert: "We couldn't find \"#{typed.truncate(40)}\". Pick a resort from the list as you type."
      end
      @crew.update(home_resort: params[:remove].present? ? nil : resort || @crew.home_resort)
      return render(json: { ok: true, home: @crew.home_resort&.name }) if request.format.json?
      return redirect_to crew_page_path(@crew.token), notice: @crew.home_resort ? "#{@crew.home_resort.name} is your crew's mountain." : "No home mountain. Your crew follows the best snow."
    end
    return head(:forbidden) if request.format.json?
    redirect_to crew_page_path(@crew.token)
  end

  private

  # A resort picked by slug (a link from a resort page) or by its name typed into the picker.
  # Everything the crew page shows, for the app's native crew screen. "me" comes from this phone's crew cookie,
  # which the app sends from its web view. Public crew data otherwise (anyone with the link sees the same).
  def native_crew_page
    url = "https://snowway.app/crew/#{@crew.token}"
    lead = @lead && (@crew.home_resort || @lead[1].positive?) ? @lead : nil
    days = ->(r) { r.snow_forecasts.where(forecast_date: Resort.forecast_window(days: 7)).order(:forecast_date).map { |d| d.snowfall_inches.to_f.round(1) } }
    card = ->(r, week, three) { { id: r.id, slug: r.slug, name: r.name, region: [ r.state_province, r.country ].compact_blank.uniq.join(", "), next_7_days_in: week, next_3_days_in: three } }
    {
      token: @crew.token, name: @crew.name, url: url, invite_text: @crew.invite_text(url, @lead, from: @me),
      home: @crew.home_resort.present?, me_id: @me&.id, creator: @me.present? && @me == @crew.creator,
      home_name: @crew.home_resort&.name, emails_on: @me&.email.present? && @me.email_unsubscribed_at.nil?,
      members: @crew.members.sort_by(&:created_at).map { |m| { id: m.id, name: m.display_name, pass: m.pass_label, me: m == @me } },
      lead: lead && card.(lead[0], lead[1], lead[2]).merge(daily_in: days.(lead[0])),
      rsvp_options: CrewMember::RSVPS.map { |k, v| { key: k, label: v } },
      my_rsvp: lead && @me&.rsvp_for(lead[0]),
      rsvps: lead ? @crew.rsvps(lead[0]).transform_values { |ms| ms.map(&:display_name) } : {},
      ranking_title: @crew.home_resort ? "Or chase the powder" : "Chasing snow? Where you can all ski this week",
      overlap: @crew.overlap?,
      ranking: @ranking.map { |r, week, three| card.(r, week, three) },
      season: CrewSkiDay.leaderboard(@crew).map { |r| { name: r[:member].display_name, days: r[:days], vertical_m: r[:vertical_m], me: r[:member] == @me } },
      next_trip: native_next_trip(@crew.next_trip),
      # 12/22: a crew of one leads with the invite; otherwise the one-tap weekend trip leads (no trip coming up).
      solo: @crew.members.size < 2,
      start_trip: (o = @me && @crew.start_trip_offer(@lead)) && {
        resort: { slug: o[:resort].slug, name: o[:resort].name }, starts_on: o[:starts_on].iso8601, ends_on: o[:ends_on].iso8601,
        label: o[:label], forecast_inches: o[:inches], everyone: o[:everyone], rooms_for: o[:rooms_for] }
    }
  end

  # The crew's trip, first on its screen: where and when, the snow for those dates, who's in, a room search for them.
  def native_next_trip(trip)
    return unless trip
    odds = trip.powder_odds unless trip.forecast?
    days = trip.forecast? ? trip.forecast_days.map { |d| d.snowfall_inches.to_f.round(1) } : nil
    { token: trip.token, resort: { slug: trip.resort.slug, name: trip.resort.name }, dates: trip.dates_label,
      countdown: trip.countdown_label, underway: trip.underway?, over: trip.over?,
      forecast_inches: (trip.forecast_inches if trip.forecast?), daily_in: days,
      odds_percent: odds&.first, odds_month: (Date::MONTHNAMES[trip.starts_on.month] if odds),
      going: trip.going.map(&:display_name), my_status: trip.status_for(@me),
      stay_path: "/resorts/#{trip.resort.slug}/stay?checkin=#{trip.starts_on.iso8601}&checkout=#{trip.ends_on.iso8601}&adults=#{trip.adults}&utm_source=ios_app&utm_medium=app&utm_campaign=crew_trip" }
  end

  def native_crew(crew, member)
    url = "https://snowway.app/crew/#{crew.token}"
    key = Rails.application.message_verifier(:crew_claim).generate(member.id, purpose: crew.token, expires_in: 2.days)
    { token: crew.token, name: crew.name, url: url, claim_path: crew_claim_path(crew.token, key: key),
      invite_text: crew.invite_text(url, crew.lead, from: member) }
  end

  # Trip dates from "Start a crew": today or later, at most Trip::MAX_DAYS long. nil when none or they don't make sense.
  def trip_dates
    from, to = Date.parse(params[:starts_on].to_s), Date.parse(params[:ends_on].to_s)
    from..to if from >= Date.current && to >= from && (to - from).to_i < Trip::MAX_DAYS
  rescue Date::Error
    nil
  end

  def chosen_resort
    Resort.find_by(slug: params[:resort_slug].presence) ||
      Resort.match_name(params[:resort_name])
  end

  def resort_names = @resort_names = Resort.order(:name).pluck(:name)

  def find_crew
    @crew = Crew.find_by!(token: params[:token])
  end

  def bot_request? = request.user_agent.blank? || request.user_agent.match?(DailyTally::BOT)

  def cookie_key = "crew_#{(@crew || Crew.new).token}"
end
