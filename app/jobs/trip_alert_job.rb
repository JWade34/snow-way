# Once a day: forecast and countdown alerts for upcoming trips (TripAlerts.daily).
class TripAlertJob < ApplicationJob
  queue_as :default

  def perform
    Trip.upcoming.includes(:resort, :crew, :rsvps).find_each { |trip| TripAlerts.daily(trip) }
  end
end
