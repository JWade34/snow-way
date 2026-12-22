# Push notifications for a trip, sent to the crew's subscribed phones (each also lands in the app's Alerts inbox).
# Real changes only: a friend joined, the live forecast starting or moving 3"+, and 7 days to go. Invite nudges for
# trips nobody else has joined live in CrewAlerts.
# At most one daily alert per trip, and friend-joined alerts at most every 2 hours.
module TripAlerts
  MOVE_INCHES = 3
  JOIN_GAP = 2.hours

  module_function

  def notify(trip, title:, body:, tag:)
    url = "/trip/#{trip.token}?utm_source=push&utm_medium=notification&utm_campaign=trip_#{tag}"
    PushSubscription.where(crew_id: trip.crew_id).find_each do |sub|
      PushDeliveryJob.perform_later(sub.id, title: title, body: body, url: url, tag: "trip-#{trip.token}", subtitle: "#{trip.crew.name} crew")
    end
  end

  def friend_joined(trip, member)
    return if trip.over? || (trip.join_alerted_at && trip.join_alerted_at > JOIN_GAP.ago)
    going, waiting = trip.going, trip.waiting
    body = waiting.any? ? "#{going.size} in. Still waiting on #{waiting.map(&:display_name).first(2).to_sentence}." : "That's everyone. Time to find a place."
    notify(trip, title: "#{member.display_name} is in for #{trip.resort.name}", body: body, tag: "joined")
    trip.update_column(:join_alerted_at, Time.current)
  end

  # The daily pass (TripAlertJob): what's worth saying about this trip today, if anything.
  def daily(trip, today = Date.current)
    return if trip.over? || trip.last_alerted_on == today
    message = daily_message(trip)
    trip.update_column(:forecast_alert_inches, trip.forecast_inches) if trip.forecast?
    return unless message
    notify(trip, **message)
    trip.update_column(:last_alerted_on, today)
  end

  def daily_message(trip)
    if trip.forecast?
      inches, before = trip.forecast_inches, trip.forecast_alert_inches
      if before.nil?
        return { title: "Live forecast is on for #{trip.resort.name}", tag: "forecast",
                 body: inches.positive? ? "#{inches}\" forecast for #{trip.dates_label}." : "No new snow forecast yet for #{trip.dates_label}. We'll tell you if that changes." }
      elsif (inches - before).abs >= MOVE_INCHES
        word = inches > before ? "up" : "down"
        solo = word == "up" && trip.crew.members.size == 1 ? " Tell the crew." : ""
        return { title: "Snow for your trip went #{word}", tag: "forecast",
                 body: "#{trip.resort.name}: #{inches}\" forecast for #{trip.dates_label}, #{word} #{(inches - before).abs}\".#{solo}" }
      end
    end
    if trip.days_to_go == 7
      { title: "7 days to #{trip.resort.name}", tag: "countdown",
        body: "#{trip.going.size} in. Find a place for #{trip.dates_label} before it fills up." }
    end
  end
end
