# Push nudges that grow a crew, sent to the crew's subscribed phones (12/22: 31 crews made in 21 days, almost all
# still one person). Two kinds, both rare on purpose so people keep notifications on for the snow:
#   - Invite nudges on day 1, 3 and 7 while the crew is still just one person, then they stop.
#     If the crew has an upcoming trip, the nudge is about the trip.
#   - A storm push to every crew when its top pick gets 6"+ in the next 7 days, at most once a week. Small crews
#     are asked to send the link; bigger ones to start a trip. A storm is real news, so it never stops.
# At most one push per crew a day, and none on a day its trip already got an alert (TripAlerts).
module CrewAlerts
  NUDGE_DAYS = [ 1, 3, 7 ].freeze
  STORM_INCHES = 6
  STORM_GAP = 7 # days

  module_function

  def run(today = Date.current)
    return unless PushSubscription.enabled?
    Crew.where(id: PushSubscription.where.not(crew_id: nil).select(:crew_id)).includes(:members).find_each do |crew|
      next if crew.trips.where(last_alerted_on: today).exists?
      message = nudge(crew, today) || storm(crew, today)
      notify(crew, **message) if message
    end
  end

  def notify(crew, title:, body:, path:, tag:)
    base, anchor = path.split("#", 2)
    url = "#{base}?utm_source=push&utm_medium=notification&utm_campaign=crew_#{tag}#{"##{anchor}" if anchor}"
    PushSubscription.where(crew_id: crew.id).find_each do |sub|
      PushDeliveryJob.perform_later(sub.id, title: title, body: body, url: url, tag: "crew-#{crew.token}-#{tag}", subtitle: "#{crew.name} crew")
    end
  end

  # The invite nudge due today, or nil. Each goes out on its day (or the next, if a run was missed), so crews older
  # than the schedule never get a burst of catch-up nudges (they get one, once). Marks it sent.
  def nudge(crew, today = Date.current)
    return if crew.members.size > 1
    age = (today - crew.created_at.to_date).to_i
    n = NUDGE_DAYS.index { |d| age == d || age == d + 1 }
    # Crews older than the schedule that never got one (made before 12/22) get the first nudge once, then no more.
    if n.nil? && age > NUDGE_DAYS.last + 1 && crew.invite_nudges_sent.zero?
      sent, n = NUDGE_DAYS.size, 0
    end
    return if n.nil? || n < crew.invite_nudges_sent
    trip = crew.trips.upcoming.includes(:resort).first
    crew.update_column(:invite_nudges_sent, sent || n + 1)
    trip ? trip_nudge(trip, n) : crew_nudge(crew, n)
  end

  def trip_nudge(trip, n)
    where = trip.resort.name
    title, body = [
      [ "Nobody's answered your #{where} trip yet", "Send it to a friend or two. They say I'm in with one tap, no app needed." ],
      [ "Still just you for #{where}, #{trip.dates_label}", "Text the trip link to one friend. It shows the snow for your dates." ],
      [ "Who's coming to #{where}?", "Last nudge from us. Send the trip to the crew and we'll keep everyone posted on the snow." ]
    ][n]
    { title:, body:, path: "/trip/#{trip.token}", tag: "invite#{n + 1}" }
  end

  def crew_nudge(crew, n)
    title, body = [
      [ "Your crew is just you so far", "Send the link to a friend. They join with one tap, no app needed." ],
      [ "Who do you ski with?", "Add them to #{crew.name}. We'll find where your passes overlap and where the snow is." ],
      [ "Crews find powder together", "Last nudge from us. Send your crew link to one friend." ]
    ][n]
    { title:, body:, path: "/crew/#{crew.token}", tag: "invite#{n + 1}" }
  end

  # A storm at the crew's top pick (its home mountain if it has one), once a week at most.
  def storm(crew, today = Date.current)
    return if crew.storm_nudged_on && crew.storm_nudged_on > today - STORM_GAP
    resort, inches = crew.lead
    return unless resort && inches.to_i >= STORM_INCHES
    crew.update_column(:storm_nudged_on, today)
    body = case crew.members.size
           when 1 then "Send your crew the link. Friends join with one tap and see the snow."
           when 2 then "Tell the crew. Who's in?"
           else "Who's in? Start a trip for it in one tap."
           end
    path = crew.members.size >= 3 ? "/crew/#{crew.token}#start-trip" : "/crew/#{crew.token}"
    { title: "#{resort.name} is getting #{inches.to_i}\" this week", body:, path:, tag: "storm" }
  end
end
