class ClosestResortsController < ApplicationController
  def show
    @place = ClosestResorts.find(params[:id])
    return redirect_to(hub_path(@place.hub_slug), status: :moved_permanently) if @place.hub_slug
    return redirect_to(@place.path, status: :moved_permanently) unless request.path == @place.path # one URL per place
    @totals = Resort.projected_totals
  end
end
