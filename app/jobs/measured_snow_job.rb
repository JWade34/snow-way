# Hourly: new snow measured by each resort's SNOTEL station in the last 12/24/48 hours (MeasuredSnow).
# Runs just before the 5 AM overnight alert so the alert uses the fresh number.
class MeasuredSnowJob < ApplicationJob
  queue_as :default

  def perform
    MeasuredSnow.refresh_all!
  end
end
