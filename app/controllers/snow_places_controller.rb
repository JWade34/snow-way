class SnowPlacesController < ApplicationController
  def index
    @places = SnowPlace.all
    @places.map { |pl| Thread.new { Rails.application.executor.wrap { pl.days } } }.each(&:join) # warm forecasts in parallel
    @places = @places.sort_by { |pl| -pl.week_total }
  end

  def show
    @place = SnowPlace.find(params[:place])
    @totals = Resort.projected_totals
  end
end
