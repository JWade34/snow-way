class SitemapsController < ApplicationController
  def index
    self.class.data(core_only: !params[:all]).each { |name, value| instance_variable_set("@#{name}", value) }
    respond_to do |format|
      format.xml
    end
  end

  # Temporary (12/31, Justin OK): pages we hid from Google that it hasn't re-read yet, so it finds their noindex sooner.
  # It shrinks as IndexStatusJob sees Google re-read them. Sent to Google only, and not listed in robots.txt.
  def removed
    @paths = IndexStatus.pending_removal
    respond_to do |format|
      format.xml
    end
  end

  def self.data(core_only: false)
    forecast_updated = SnowForecast.group(:resort_id).maximum(:created_at)
    { core_only: core_only, resorts: Resort.order(:name), forecast_updated: forecast_updated,
      latest: forecast_updated.values.max&.to_date || Date.current }
  end
end
