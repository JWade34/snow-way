class SnowTimingsController < ApplicationController
  def show
    @timing = SnowTiming.find(params[:state])
  end
end
