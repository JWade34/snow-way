class SnowmobileRentalsController < ApplicationController
  def index
    @towns = SnowmobileTown.all
    @totals = Resort.projected_totals
  end

  def show
    @town = SnowmobileTown.find(params[:id])
    @totals = Resort.projected_totals
  end
end
