# One Resend delivery event (from the webhook): delivered, opened, clicked, bounced, complained...
# Stores who it was for by subscriber or crew member id, never the address.
class EmailEvent < ApplicationRecord
  # Which of our emails a subject line belongs to.
  KINDS = [
    [ /\APowder alert:/, "powder_alert" ], [ /\AWhere it's snowing this week|The SnowWay app is out/, "weekly_report" ],
    [ /\ANew England ski forecast/, "new_england_report" ], [ /\AYou're on the SnowWay|is here ❄️/, "welcome" ],
    [ /\AWhen to ski|\AWhere to ski this month/, "follow_up" ], [ /\AGetting ready for your trip/, "trip_reminder" ],
    [ /\AOne small change to SnowWay emails/, "heads_up" ]
  ].freeze

  def self.kind_for(subject) = KINDS.find { |re, _| subject.to_s.match?(re) }&.last || "other"
  def self.recent(days = 7) = where(occurred_at: days.days.ago..)
end
