# The trip planner: pick dates and who's going, get the best resorts for that trip, and start it in one tap.
class PlansController < ApplicationController
  # The iPhone app creates trips from its native Plan tab (no page to carry a form token).
  skip_forgery_protection only: :create, if: -> { request.headers["X-SnowWay-Native"] == "1" }
  include CrewCookies


  def show
    @date_options = TripPlanner.date_options
    @when = custom_dates || @date_options.find { |o| o.key == params[:when] } || @date_options.first
    @where = params[:where].to_s.squish.truncate(60, omission: "")
    resort, state = TripPlanner.resolve_where(@where)
    @where_label = resort&.name || state
    @crews = my_crews
    # Default to a crew with friends in it; a solo "Mammoth trip" crew shouldn't swallow the next trip somewhere else.
    @crew = @crews.find { |c| c.token == params[:crew] } || (params[:crew] == "none" ? nil : @crews.find { |c| c.members.size > 1 })
    @pass = params[:pass].presence_in(Resort::PICKABLE_PASSES.keys)
    @where_missed = @where.present? && !@where.casecmp?("anywhere") && @where_label.nil?
    @planner = TripPlanner.new(starts_on: @when.starts_on, ends_on: @when.ends_on, crew: @crew, pass: @pass, resort: resort, state: state)
    @picks = @planner.picks
  end

  # "Send to the crew": makes the trip (and a crew for it when there's none yet), says you're in, opens its page.
  def create
    resort = Resort.find_by!(slug: params[:resort])
    starts_on, ends_on = Date.parse(params[:starts_on].to_s), Date.parse(params[:ends_on].to_s)
    raise Date::Error if ends_on < Date.current # a weekend that's already over
    # The app sends one key per tap: a retry or double tap of the same tap returns the trip it already made.
    idem = params[:idem].to_s[/\A[\w-]{8,64}\z/] && "idem:plan:#{params[:idem]}"
    if idem && (made = Rails.cache.read(idem)) && (trip = Trip.find_by(token: made))
      me = crew_member_for(trip.crew) || trip.created_by
      return render(json: native_trip(trip, trip.crew, me))
    end
    crew = my_crews.find { |c| c.token == params[:crew] }
    crew ||= Crew.create!(name: "#{resort.name} trip".truncate(40, omission: ""))
    me = join_crew(crew)
    # A name this phone already gave in another crew goes on the invite too ("Alex wants to ski...").
    if me && me.name.blank? && (known = (my_crews - [ crew ]).filter_map { |c| crew_member_for(c)&.name.presence }.first)
      me.update(name: known)
    end
    # The same crew, resort and dates is the same trip: a second tap (or a second phone) opens it, never a copy.
    trip = crew.trips.find_by(resort: resort, starts_on: starts_on, ends_on: ends_on)
    unless trip
      trip = crew.trips.create!(resort: resort, starts_on: starts_on, ends_on: ends_on, created_by: me)
      trip.rsvps.create!(crew_member: me, status: "in") if me
    end
    Rails.cache.write(idem, trip.token, expires_in: 10.minutes) if idem
    return render(json: native_trip(trip, crew, me)) if request.format.json?
    redirect_to trip_page_path(trip.token, created: 1)
  rescue Date::Error, ActiveRecord::RecordInvalid
    return render(json: { error: "Those dates didn't work. Pick a weekend and try again." }, status: :unprocessable_entity) if request.format.json?
    redirect_to plan_path, alert: "Those dates didn't work. Pick a weekend and try again."
  end
  private

  # The iPhone app's "Send to the crew": the new trip as data, so the app opens the share sheet right away. The claim
  # link lets the app's web view remember the crew (the trip may have made a new one).
  def native_trip(trip, crew, me)
    url = "https://snowway.app/trip/#{trip.token}"
    key = me && Rails.application.message_verifier(:crew_claim).generate(me.id, purpose: crew.token, expires_in: 2.days)
    { token: trip.token, url: url, share_url: me ? "#{url}?from=#{me.id}" : url, title: trip.title, dates: trip.dates_label,
      share_text: trip.invite_text, ask_name: me.present? && me.name.blank?,
      resort: trip.resort.name, crew_name: crew.name,
      crew_token: crew.token, claim_path: key && crew_claim_path(crew.token, key: key) }
  end

  # Dates someone picked: today or later, at most Trip::MAX_DAYS long.
  def custom_dates
    from, to = Date.parse(params[:starts_on].to_s), Date.parse(params[:ends_on].to_s)
    return unless from >= Date.current && to >= from && (to - from).to_i < Trip::MAX_DAYS
    TripPlanner::DateOption.new(key: "custom", label: "Your dates", starts_on: from, ends_on: to)
  rescue Date::Error
    nil
  end
end
