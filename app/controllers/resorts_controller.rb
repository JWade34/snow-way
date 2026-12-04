class ResortsController < ApplicationController
  before_action :set_resort, only: [ :show, :best_time, :where_to_stay, :stay, :lift_tickets, :weather, :webcams, :trail_map ]

  def index
    @resorts = case params[:sort]
    when "name"
      Resort.north_america.order(:name)
    when "state"
      Resort.north_america.order(:state_province, :name)
    when "recent"
      Resort.north_america.by_recent_snow
    else
      Resort.north_america.by_most_snow
    end
  end

  def show
    @summary = ResortSummary.new(@resort)
    @daily_forecasts = @summary.forecasts
  end

  def best_time
    @summary = ResortSummary.new(@resort)
  end

  def where_to_stay
    @lodging = Lodging.for(@resort) or raise ActiveRecord::RecordNotFound
    @summary = ResortSummary.new(@resort)
  end

  # Places to stay for given dates, for every resort (where-to-stay guides only cover 50). Powder alerts, crew trip
  # emails and the Thursday report link here instead of straight to Booking.com: Stay22's Let Me Allez only turns
  # booking links into commission links on snowway.app pages, so a bare Booking.com link in an email earns nothing.
  # Dates come from the link (checkin, checkout), else the storm window, else 2 to 5 days out.
  def stay
    @summary = ResortSummary.new(@resort)
    @storm = Affiliate.storm(@summary)
    @checkin, @checkout = stay_dates
    @adults = params[:adults].to_i.clamp(1, 16).then { |n| params[:adults].present? ? n : 2 }
    @lodging = Lodging.for(@resort)
  end

  def lift_tickets
    @tickets = LiftTickets.for(@resort) or raise ActiveRecord::RecordNotFound
    @summary = ResortSummary.new(@resort)
  end

  # "[resort] weather": hourly and 7-day mountain weather (searched 3-5x more than "snow report").
  def weather
    @summary = ResortSummary.new(@resort)
  end

  # Only for resorts with an official webcam / trail map link (db/resort_links.yml).
  def webcams
    @links = ResortLinks.for(@resort)
    raise ActiveRecord::RecordNotFound unless @links["webcams"]
    @summary = ResortSummary.new(@resort)
  end

  def trail_map
    @links = ResortLinks.for(@resort)
    raise ActiveRecord::RecordNotFound unless @links["trail_map"]
    @summary = ResortSummary.new(@resort)
  end

  private

  def stay_dates
    checkin = (Date.iso8601(params[:checkin].to_s) rescue nil)
    checkout = (Date.iso8601(params[:checkout].to_s) rescue nil)
    checkin = nil unless checkin && checkin >= Date.current && checkin <= Date.current + 365
    checkin ||= @storm ? @storm[:checkin] : Date.current + 2
    checkout = checkin + 3 unless checkout && checkout > checkin && checkout <= checkin + 21
    [ checkin, checkout ]
  end

  def set_resort
    @resort = Resort.includes(:snow_forecasts).find_by(slug: params[:id]) || Resort.find(params[:id])
  end
end
