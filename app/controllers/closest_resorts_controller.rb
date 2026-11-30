class ClosestResortsController < ApplicationController
  def show
    @place = ClosestResorts.find(params[:id])
    @totals = Resort.projected_totals
  end
end
