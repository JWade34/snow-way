# A trip's page: one page for the person who made it and every friend who opens the link. Joining from it joins the
# trip's crew (same cookie as crew links) and answers I'm in / Maybe in one tap.
class TripsController < ApplicationController
  include CrewCookies

  rate_limit to: 30, within: 1.hour, only: [ :rsvp ], with: -> { head :too_many_requests }
  before_action :find_trip

  def show
    @crew = @trip.crew
    @me = crew_member_for(@crew)
    @status = @trip.status_for(@me)
    @inviter = @crew.members.find_by(id: params[:from]) unless @me
  end

  def rsvp
    status = params[:status].presence_in(TripRsvp::STATUSES.keys) or return redirect_to(trip_page_path(@trip.token))
    me = join_crew(@trip.crew, from: @trip.crew.members.find_by(id: params[:from]))
    return redirect_to(trip_page_path(@trip.token), alert: "This crew is full.") unless me&.persisted?
    rsvp = @trip.rsvps.find_or_initialize_by(crew_member: me)
    newly_in = status == "in" && rsvp.status != "in"
    rsvp.update!(status: status)
    TripAlerts.friend_joined(@trip.reload, me) if newly_in && @trip.created_by_id != me.id
    redirect_to trip_page_path(@trip.token, joined: (status == "in" ? 1 : nil))
  end

  # Only the person who made the trip can cancel it. The crew stays.
  def destroy
    me = crew_member_for(@trip.crew)
    return redirect_to(trip_page_path(@trip.token)) unless me && @trip.created_by_id == me.id
    name = @trip.resort.name
    @trip.destroy
    redirect_to crew_page_path(@trip.crew.token), notice: "Your #{name} trip is cancelled. The crew is still here."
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
end
