class SnowPlacesController < ApplicationController
  def show
    @place = SnowPlace.find(params[:place])
    @totals = Resort.projected_totals
  end
end
