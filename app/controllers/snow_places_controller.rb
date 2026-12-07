class SnowPlacesController < ApplicationController
  def show
    @place = SnowPlace.find(params[:place])
  end
end
