# Daily: 3 days before a crew trip starts, emails each member who opted in to crew emails (once per trip).
class TripReminderJob < ApplicationJob
  queue_as :default
  DAYS_BEFORE = 3

  def perform(today = Date.current)
    Trip.where(reminder_sent_at: nil, starts_on: today..(today + DAYS_BEFORE)).includes(:resort, crew: :members).find_each do |trip|
      members = trip.crew.members.select(&:emailable?)
      members.each_with_index { |m, i| CrewMailer.trip_soon(m, trip).deliver_later(wait: (i * 2).seconds) }
      trip.update_column(:reminder_sent_at, Time.current)
    end
  end
end
