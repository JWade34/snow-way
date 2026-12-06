class RefreshSnowForecastsJob < ApplicationJob
  queue_as :default

  # resort_ids: refresh only these resorts (e.g. newly added ones); nil refreshes all.
  def perform(resort_ids = nil)
    Rails.logger.info "Starting snow forecast refresh..."

    scope = resort_ids ? Resort.where(id: resort_ids) : Resort.all
    failed = []
    scope.find_each do |resort|
      begin
        SnowForecast.refresh_forecasts_for!(resort)
      rescue => e
        failed << resort
        Rails.logger.error "Failed to refresh forecasts for #{resort.name}: #{e.message}"
      end

      # Rate limiting - Open-Meteo allows 10,000 requests/day
      sleep 0.2
    end

    # One more slow pass for the ones that failed (usually a brief rate limit), so a resort's forecast doesn't sit
    # a whole cycle old.
    still = failed.reject do |resort|
      sleep 2
      SnowForecast.refresh_forecasts_for!(resort)
      true
    rescue => e
      Rails.logger.error "Retry failed for #{resort.name}: #{e.message}"
      false
    end
    Rails.logger.info "Snow forecast refresh complete! #{failed.size} retried, #{still.size} still failed"
    Rails.cache.write(Api::AppController::REFRESHED_KEY, Time.current) if resort_ids.nil? # the app feed's version

    # New pages go to IndexNow right away; forecast pages are resubmitted once a day.
    if resort_ids.nil?
      begin
        SnowDepth.refresh_all! # measured snow on the ground at each resort's station
      rescue => e
        Rails.logger.error "Snow depth refresh failed: #{e.message}"
      end
      IndexNowJob.perform_later
      PowderAlertJob.perform_later
    end
  end
end
