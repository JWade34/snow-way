class Admin::GrowthController < Admin::BaseController
  def show
    @days = params[:days].to_i.presence_in([ 7, 28, 90 ]) || 28
    @report = GrowthReport.trailing(@days)
    @totals = @report.totals
    @prev = @report.previous_totals
    @series = @report.weekly_series
  end

  # Runs the App Store sync now instead of waiting for 5:30am (checks the key works).
  def app_store_sync
    AppStoreSyncJob.perform_later
    redirect_to admin_growth_path(days: params[:days]), notice: "App Store sync started. Reload in a minute to see the result."
  end

  # Runs the Google Play sync now instead of waiting for 5:45am (checks the bucket and permissions work).
  def play_store_sync
    PlayStoreSyncJob.perform_later
    redirect_to admin_growth_path(days: params[:days]), notice: "Google Play sync started. Reload in a minute to see the result."
  end
end
