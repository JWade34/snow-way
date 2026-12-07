class HighwaysController < ApplicationController
  def show
    @highway = Highway.find(params[:highway])
    @highway.stops.map { |s| Thread.new { Rails.application.executor.wrap { s.place.days } } }.each(&:join) # warm forecasts in parallel
  end
end
