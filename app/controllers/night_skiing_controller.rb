class NightSkiingController < ApplicationController
  def index
    @entries = NightSkiing.all
    @totals = Resort.projected_totals
  end

  def state
    @state, @entries = NightSkiing.find_state(params[:state])
    @totals = Resort.projected_totals
  end
end
