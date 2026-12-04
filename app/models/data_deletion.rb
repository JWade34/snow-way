# Deletes what SnowWay holds for one email address, for requests from /delete-my-data.
#   bin/rails "data:delete[rider@example.com]"            (dry run: counts only)
#   CONFIRM=yes bin/rails "data:delete[rider@example.com]"
# Founding member payment records stay (tax and accounting, and they prove the Pro perk). PostHog keeps an anonymous
# profile under AnalyticsId.for(email); delete that person in PostHog by hand with the id this prints.
module DataDeletion
  module_function

  def plan(email)
    address = email.to_s.strip.downcase
    subscribers = Subscriber.where("lower(email) = ?", address)
    members = CrewMember.where("lower(email) = ?", address)
    { subscribers: subscribers, crew_members: members,
      email_events: EmailEvent.where(subscriber_id: subscribers.select(:id)).or(EmailEvent.where(crew_member_id: members.select(:id))),
      founding_members: FoundingMember.where("lower(email) = ?", address), analytics_id: AnalyticsId.for(address) }
  end

  # Removes signups and alerts, removes the person from crews, and drops their email event history.
  def delete!(email)
    p = plan(email)
    ApplicationRecord.transaction do
      p[:email_events].delete_all
      p[:subscribers].destroy_all
      p[:crew_members].destroy_all
    end
    p
  end
end
