class BikeParksController < ApplicationController
  def index
    @parks = BikePark.all
    @regions = BikePark.by_region
    @states = BikePark.states
  end

  def show
    @park = BikePark.find(params[:id])
  end

  def state
    @state, @parks = BikePark.find_state(params[:state])
  end

  def near_me
    @parks = BikePark.all
  end
end
