# Refreshes every pass, mountain-town and city forecast (and SNOTEL snow depth) in the background,
# so the first visitor or crawler after the cache expires never waits on Open-Meteo or USDA.
# Cities and weather_title towns use the 14-day detailed forecast; passes the 7-day one. One call per place either way.
class WarmSnowPlacesJob < ApplicationJob
  queue_as :default

  def perform
    SnowPlace.all.each do |place|
      if place.detailed?
        PlaceForecast.refresh_detailed(place.latitude, place.longitude)
      else
        PlaceForecast.refresh(place.latitude, place.longitude)
      end
      place.measured
      sleep 0.2
    end
  end
end
