# Refreshes every pass and mountain-town forecast (and SNOTEL snow depth) in the background,
# so the first visitor or crawler after the cache expires never waits on Open-Meteo or USDA.
class WarmSnowPlacesJob < ApplicationJob
  queue_as :default

  def perform
    SnowPlace.all.each do |place|
      PlaceForecast.refresh(place.latitude, place.longitude)
      place.measured
      sleep 0.2
    end
  end
end
