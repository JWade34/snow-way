# The planning facts for a trip to one resort, shared by the app's Plan tab and trip page: where to fly, when it
# opened, what a lift ticket costs, and the pages that book and pack the trip.
module TripFacts
  def self.for(resort)
    tickets = LiftTickets.for(resort)
    { airport_name: resort.airport_name, opening: resort.opening_label,
      lift_ticket: (tickets && LiftTickets.top_price(tickets)&.round),
      lift_tickets_path: ("/resorts/#{resort.slug}/lift-tickets" if tickets),
      lift_ticket_line: (tickets && lift_ticket_line(tickets)),
      stay_path: ("/resorts/#{resort.slug}/where-to-stay" if Lodging.slugs.include?(resort.slug)) }.compact
  end

  # The detail under the app's "Lift ticket prices" row: the sourced top window price, and "cheaper online ahead" only
  # where db/lift_tickets.yml says the resort prices advance tickets lower.
  def self.lift_ticket_line(tickets)
    price = LiftTickets.top_price(tickets)&.round or return
    "Up to $#{price} at the window#{", cheaper online ahead" if tickets["advance_cheaper"]}"
  end

  # "Gear reviewers like": the same seasonal guide as the website's gear strip (it carries the Amazon links).
  def self.gear_path(today = Date.current) = "/guides/#{GearPicks.warm(today).guide.last}"
end
