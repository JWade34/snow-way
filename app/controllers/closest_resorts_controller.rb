class ClosestResortsController < ApplicationController
  def show
    @place = ClosestResorts.find(params[:id])
    return redirect_to(@place.path, status: :moved_permanently) unless request.path == @place.path # one URL per place
    @totals = Resort.projected_totals
  end
end
