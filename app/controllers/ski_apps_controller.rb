# /best-ski-apps and /snowway-vs-<app>: SnowWay compared with other ski and snow apps (db/ski_apps.yml).
class SkiAppsController < ApplicationController
  def index
    @apps = SkiApp.all
    @snowway = SkiApp.snowway
  end

  def show
    @app = SkiApp.find(params[:id])
    @snowway = SkiApp.snowway
  end
end
