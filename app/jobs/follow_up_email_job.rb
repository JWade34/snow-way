# Daily: the one follow-up email (SubscriberMailer#follow_up) to people who signed up 3 to 10 days ago, once per
# address. Skipped Wednesdays and Thursdays so it never lands right next to the Thursday report. Only signups from
# FIRST_SIGNUP on (when it launched), never unsubscribed people (which includes the 12/2 bot rows).
class FollowUpEmailJob < ApplicationJob
  queue_as :default

  FIRST_SIGNUP = Time.utc(2026, 12, 3)

  def perform(today = Time.current.in_time_zone("America/Denver").to_date)
    return if today.wednesday? || today.thursday?

    already = Subscriber.where.not(follow_up_sent_at: nil).select(:email)
    Subscriber.where(unsubscribed_at: nil, follow_up_sent_at: nil, created_at: [ FIRST_SIGNUP, 10.days.ago ].max..3.days.ago)
      .where.not(email: already).order(:created_at).group_by(&:email).each_value do |rows|
        pick = rows.find(&:resort_id) || rows.first
        SubscriberEmailJob.perform_later("follow_up", rows.map(&:id), pick)
      end
  end
end
