class EmbedsController < ApplicationController
  # The embed is meant to be framed on other sites.
  after_action :allow_framing, only: [ :powder_rankings, :resort, :place ]

  def widget
  end

  def powder_rankings
    totals = Resort.projected_totals
    @limit = params.fetch(:limit, 5).to_i.clamp(3, 10)
    totals = totals.slice(*Resort.north_america.ids)
    @resorts = Resort.where(id: totals.sort_by { |_, v| -v }.first(@limit).map(&:first)).to_a.sort_by { |r| -totals[r.id] }
    @totals = totals
    render layout: "embed"
  end

  def resort
    @resort = Resort.includes(:snow_forecasts).find_by!(slug: params[:id])
    @summary = ResortSummary.new(@resort)
    render layout: "embed"
  end

  # Any place by coordinates: /embed/forecast?lat=61.13&lon=-145.73&name=Thompson+Pass&link=/snowmobile-rentals/valdez
  def place
    @lat, @lon = Float(params[:lat], exception: false), Float(params[:lon], exception: false)
    raise ActionController::RoutingError, "Not Found" unless @lat&.between?(-90, 90) && @lon&.between?(-180, 180)
    @name = params[:name].to_s.squish.first(40).presence || "Snow forecast"
    link = params[:link].to_s
    @link = "https://snowway.app#{link.match?(%r{\A/[a-z0-9/-]{0,80}\z}) ? link : "/snow-forecast-map"}"
    days = PlaceForecast.for(@lat, @lon) || []
    @recent = days.first(2).sum(&:inches) # past_days: 2 puts the last two days first
    @days = days.drop(2).first(7)
    render layout: "embed"
  end

  private

  def allow_framing
    response.headers.delete("X-Frame-Options")
    response.headers["Content-Security-Policy"] = "frame-ancestors *"
  end
end
