# The planning facts for a trip to one resort, shared by the app's Plan tab and trip page: where to fly, when it
# opened, what a lift ticket costs, and the pages that book and pack the trip.
module TripFacts
  def self.for(resort)
    tickets = LiftTickets.for(resort)
    { airport_name: resort.airport_name, opening: resort.opening_label,
      lift_ticket: (tickets && LiftTickets.top_price(tickets)&.round),
      lift_tickets_path: ("/resorts/#{resort.slug}/lift-tickets" if tickets),
      stay_path: ("/resorts/#{resort.slug}/where-to-stay" if Lodging.slugs.include?(resort.slug)) }.compact
  end

  # "Gear reviewers like": the same seasonal guide as the website's gear strip (it carries the Amazon links).
  def self.gear_path(today = Date.current) = "/guides/#{GearPicks.warm(today).guide.last}"
end
