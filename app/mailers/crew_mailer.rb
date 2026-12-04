# Emails to crew members who opted in on the crew page (CrewMember#emailable?). Each has its own one-click unsubscribe.
class CrewMailer < ApplicationMailer
  helper ApplicationHelper

  # "Getting ready for your trip to Vail": sent once, 3 days before a crew trip starts (TripReminderJob).
  def trip_soon(member, trip)
    @member, @trip, @resort = member, trip, trip.resort
    @utm = "utm_source=email&utm_medium=crew&utm_campaign=trip_reminder"
    @unsubscribe_url = crew_unsubscribe_url(member.email_token)
    headers["List-Unsubscribe"] = "<#{@unsubscribe_url}>"
    headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"
    mail to: member.email, subject: "Getting ready for your trip to #{@resort.name}"
  end
end
