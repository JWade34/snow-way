class GuidesController < ApplicationController
  include CrewCookies

  def index
    @guides = Guide.all
    # The app's Plan tab lands here: this phone's upcoming trips come first.
    @my_trips = Trip.upcoming.where(crew_id: my_crews.map(&:id)).includes(:resort, :crew, :rsvps).limit(5) if native_app?
  end

  def topic
    @topic = GuideTopic.find(params[:topic])
    @guides = @topic.guides
  end

  def show
    @guide = Guide.find(params[:id])
    @topic = GuideTopic.primary_for(@guide.slug)
    @totals = Resort.projected_totals
    @top = Resort.north_america.where(id: @totals.slice(*Resort.north_america.ids).sort_by { |_, v| -v }.first(5).map(&:first)).to_a.sort_by { |r| -@totals[r.id] }
  end
end
