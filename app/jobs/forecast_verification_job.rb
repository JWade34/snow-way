# Daily: freeze today's forecast and record what the stations measured, for scoring our snowfall numbers later.
class ForecastVerificationJob < ApplicationJob
  queue_as :default

  def perform
    snapshots = ForecastSnapshot.capture!
    observations = SnowObservation.record!
    Rails.logger.info "Forecast verification: #{snapshots} forecast days saved, #{observations} station days recorded"
  end
end
