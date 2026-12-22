# A trip's page: one page for the person who made it and every friend who opens the link. Joining from it joins the
# trip's crew (same cookie as crew links) and answers I'm in / Maybe in one tap.
class TripsController < ApplicationController
  include CrewCookies

  before_action :find_trip
  # The iPhone app's native trip screen answers and cancels with its crew cookie, not a page's form token.
  skip_forgery_protection only: [ :rsvp, :destroy, :name ], if: -> { request.headers["X-SnowWay-Native"] == "1" }

  def show
    @crew = @trip.crew
    @me = crew_member_for(@crew)
    @status = @trip.status_for(@me)
    @inviter = @crew.members.find_by(id: params[:from]) unless @me
    render json: native_trip_page if request.format.json?
  end

  def rsvp
    status = params[:status].presence_in(TripRsvp::STATUSES.keys)
    return(request.format.json? ? render(json: { error: "Pick I'm in, Maybe or Can't make it." }, status: :unprocessable_entity) : redirect_to(trip_page_path(@trip.token))) unless status
    me = join_crew(@trip.crew, from: @trip.crew.members.find_by(id: params[:from]))
    unless me&.persisted?
      return render(json: { error: "This crew is full." }, status: :unprocessable_entity) if request.format.json?
      return redirect_to(trip_page_path(@trip.token), alert: "This crew is full.")
    end
    rsvp = @trip.rsvps.find_or_initialize_by(crew_member: me)
    newly_in = status == "in" && rsvp.status != "in"
    rsvp.update!(status: status)
    TripAlerts.friend_joined(@trip.reload, me) if newly_in && @trip.created_by_id != me.id
    if request.format.json?
      # Someone new to the crew: a one-time link the app's web view opens, so this phone stays "you" in the crew.
      key = Rails.application.message_verifier(:crew_claim).generate(me.id, purpose: @trip.crew.token, expires_in: 2.days)
      return render(json: { ok: true, claim_path: crew_claim_path(@trip.crew.token, key: key) })
    end
    redirect_to trip_page_path(@trip.token, joined: (status == "in" ? 1 : nil))
  end

  # Only the person who made the trip can cancel it. The crew stays.
  def destroy
    me = crew_member_for(@trip.crew)
    unless me && @trip.created_by_id == me.id
      return head(:forbidden) if request.format.json?
      return redirect_to(trip_page_path(@trip.token))
    end
    name = @trip.resort.name
    @trip.destroy
    return render(json: { ok: true, crew_token: @trip.crew.token }) if request.format.json?
    redirect_to crew_page_path(@trip.crew.token), notice: "Your #{name} trip is cancelled. The crew is still here."
  end

  # "Your first name": so the invite says "Alex wants to ski Mammoth", not "A friend".
  def name
    me = crew_member_for(@trip.crew)
    me&.update(name: clean_name) if clean_name
    # The apps' "Who's coming?" step: the saved name and the invite text that now leads with it.
    return render(json: { ok: me.present?, name: me&.name, share_text: @trip.reload.invite_text }) if request.format.json?
    redirect_to trip_page_path(@trip.token, anchor: "invite")
  end

  # "Flying from?": this person's home airport, so their flight link is their real round trip.
  def airport
    me = crew_member_for(@trip.crew)
    code = params[:home_airport].to_s.strip.upcase[/\A[A-Z]{3}\z/]
    me&.update(home_airport: code)
    redirect_to trip_page_path(@trip.token, anchor: "stay")
  end

  # Add to calendar: an all-day event for the trip dates.
  def calendar
    url = trip_page_url(@trip.token, host: "snowway.app", protocol: "https")
    lines = [ "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//SnowWay//Trip//EN", "BEGIN:VEVENT",
              "UID:trip-#{@trip.token}@snowway.app", "DTSTAMP:#{Time.now.utc.strftime('%Y%m%dT%H%M%SZ')}",
              "DTSTART;VALUE=DATE:#{@trip.starts_on.strftime('%Y%m%d')}", "DTEND;VALUE=DATE:#{(@trip.ends_on + 1).strftime('%Y%m%d')}",
              "SUMMARY:#{@trip.title} (#{@trip.crew.name})".gsub(/[,;\\]/) { |c| "\\#{c}" }, "URL:#{url}",
              "DESCRIPTION:Snow\\, who's in and places to stay: #{url}", "END:VEVENT", "END:VCALENDAR" ]
    send_data lines.join("\r\n") + "\r\n", type: "text/calendar", disposition: "attachment", filename: "snowway-#{@trip.resort.slug}-trip.ics"
  end

  private

  def find_trip
    @trip = Trip.includes(:resort, :rsvps, crew: :members).find_by!(token: params[:token])
  end

  private def native_trip_page
    url = trip_page_url(@trip.token, host: "snowway.app", protocol: "https")
    going, waiting = @trip.going, @trip.waiting
    odds = @trip.powder_odds unless @trip.forecast?
    facts = TripFacts.for(@trip.resort) # stay_path there is the where-to-stay guide; here stay_path is the lodging search
    {
      token: @trip.token, title: @trip.title, url: url, share_url: @me ? "#{url}?from=#{@me.id}" : url,
      share_text: @trip.invite_text,
      resort: { slug: @trip.resort.slug, name: @trip.resort.name, airport: @trip.resort.nearest_airport_code },
      crew: { token: @crew.token, name: @crew.name },
      dates: @trip.dates_label, starts_on: @trip.starts_on.iso8601, ends_on: @trip.ends_on.iso8601,
      countdown: @trip.countdown_label, over: @trip.over?, adults: @trip.adults,
      forecast: @trip.forecast?, forecast_inches: (@trip.forecast_inches if @trip.forecast?),
      odds_percent: odds&.first, odds_month: (Date::MONTHNAMES[@trip.starts_on.month] if odds),
      forecast_from: (@trip.ends_on - (Trip::FORECAST_DAYS - 1)).iso8601,
      me_id: @me&.id, ask_name: @me.present? && @me.name.blank?, status: @status, creator: @me.present? && @trip.created_by_id == @me.id,
      statuses: TripRsvp::STATUSES.map { |k, v| { key: k, label: v } },
      going: going.map(&:display_name), waiting: waiting.map(&:display_name),
      # The app says "You" instead of your own name (or "A friend"), then everyone else who's in.
      # People with no name are counted, not called "A friend".
      going_me: @me.present? && going.include?(@me), going_others: (going - [ @me ]).filter_map { |m| m.name.presence },
      going_unnamed: (going - [ @me ]).count { |m| m.name.blank? },
      stay_path: "/resorts/#{@trip.resort.slug}/stay?checkin=#{@trip.starts_on.iso8601}&checkout=#{@trip.ends_on.iso8601}&adults=#{@trip.adults}&utm_source=ios_app&utm_medium=app&utm_campaign=trip",
      calendar_url: trip_calendar_url(@trip.token, host: "snowway.app", protocol: "https"),
      recap: native_recap,
      airport_name: facts[:airport_name], opening: facts[:opening], lift_ticket: facts[:lift_ticket],
      lift_tickets_path: facts[:lift_tickets_path], lift_ticket_line: facts[:lift_ticket_line],
      where_to_stay_path: facts[:stay_path], gear_path: TripFacts.gear_path
    }
  end

  # Once the trip starts: each person's days, vertical, runs and top speed in its dates, and a line for the group chat.
  def native_recap
    rows = @trip.recap
    return if rows.empty?
    feet = ->(m) { (m * 3.28084).round }
    total = rows.sum { |r| r[:vertical_m] }
    lead = rows.first
    { title: @trip.over? ? "How the trip went" : "The trip so far",
      rows: rows.map { |r| { name: r[:member].display_name, me: r[:member] == @me, days: r[:days], vertical_m: r[:vertical_m], vertical_ft: feet.(r[:vertical_m]),
                             runs: r[:runs], top_speed_ms: r[:top_speed_ms].round(1), top_mph: (r[:top_speed_ms] * 2.23694).round } },
      total_vertical_m: total, total_vertical_ft: feet.(total),
      share_text: "#{@trip.resort.name}, #{@trip.dates_label}: #{rows.size == 1 ? "1 of us" : "#{rows.size} of us"} skied #{ActiveSupport::NumberHelper.number_to_delimited(feet.(total))} vertical feet. #{lead[:member].display_name} led with #{ActiveSupport::NumberHelper.number_to_delimited(feet.(lead[:vertical_m]))}." }
  end
end
