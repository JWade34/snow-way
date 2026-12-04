# Every crew, who's in it and what they've done: the detail behind "Crews started" on the Growth tab.
class Admin::CrewsController < Admin::BaseController
  def index
    @crews = Crew.includes(:home_resort, :trips, members: :invited_by).order(created_at: :desc).to_a
    @members = @crews.flat_map(&:members)
  end
end
