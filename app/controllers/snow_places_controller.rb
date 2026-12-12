class SnowPlacesController < ApplicationController
  def index
    @places = SnowPlace.all
    warm(@places)
    @places = @places.sort_by { |pl| -pl.week_total }
  end

  # /city-snow-forecasts: every city page, most snow this week first.
  def cities
    @places = SnowPlace.cities
    warm(@places)
    @places = @places.sort_by { |pl| -pl.week_total }
  end

  def show
    @place = SnowPlace.find(params[:place])
    @totals = Resort.projected_totals
    render(@place.city? ? "city" : "show")
  end

  private

  def warm(places)
    places.map { |pl| Thread.new { Rails.application.executor.wrap { pl.days } } }.each(&:join) # warm forecasts in parallel
  end
end
