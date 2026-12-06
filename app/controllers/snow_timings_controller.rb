class SnowTimingsController < ApplicationController
  def show
    if params[:state] == NewEnglandSnowfall::SLUG
      @study = NewEnglandSnowfall.new
      return render :new_england
    end
    @timing = SnowTiming.find(params[:state])
  end
end
