# The trip planner: pick dates and who's going, get the best resorts for that trip, and start it in one tap.
class PlansController < ApplicationController
  include CrewCookies

  rate_limit to: 20, within: 1.hour, only: [ :create ], with: -> { head :too_many_requests }

  def show
    @date_options = TripPlanner.date_options
    @when = custom_dates || @date_options.find { |o| o.key == params[:when] } || @date_options.first
    @where = params[:where].to_s.squish.truncate(60, omission: "")
    resort, state = TripPlanner.resolve_where(@where)
    @where_label = resort&.name || state
    @crews = my_crews
    @crew = @crews.find { |c| c.token == params[:crew] } || (params[:crew] == "none" ? nil : @crews.first)
    @pass = params[:pass].presence_in(Resort::PICKABLE_PASSES.keys)
    @where_missed = @where.present? && !@where.casecmp?("anywhere") && @where_label.nil?
    @planner = TripPlanner.new(starts_on: @when.starts_on, ends_on: @when.ends_on, crew: @crew, pass: @pass, resort: resort, state: state)
    @picks = @planner.picks
  end

  # "Send to the crew": makes the trip (and a crew for it when there's none yet), says you're in, opens its page.
  def create
    resort = Resort.find_by!(slug: params[:resort])
    starts_on, ends_on = Date.parse(params[:starts_on].to_s), Date.parse(params[:ends_on].to_s)
    crew = my_crews.find { |c| c.token == params[:crew] }
    crew ||= Crew.create!(name: "#{resort.name} trip".truncate(40, omission: ""))
    me = join_crew(crew)
    trip = crew.trips.create!(resort: resort, starts_on: starts_on, ends_on: ends_on, created_by: me)
    trip.rsvps.create!(crew_member: me, status: "in") if me
    redirect_to trip_page_path(trip.token, created: 1)
  rescue Date::Error, ActiveRecord::RecordInvalid
    redirect_to plan_path, alert: "Those dates didn't work. Pick a weekend and try again."
  end
  private

  # Dates someone picked: today or later, at most Trip::MAX_DAYS long.
  def custom_dates
    from, to = Date.parse(params[:starts_on].to_s), Date.parse(params[:ends_on].to_s)
    return unless from >= Date.current && to >= from && (to - from).to_i < Trip::MAX_DAYS
    TripPlanner::DateOption.new(key: "custom", label: "Your dates", starts_on: from, ends_on: to)
  rescue Date::Error
    nil
  end
end
