# The "make the trip" links in the storm alert and Thursday emails: rooms, flights, lift tickets and gear for one resort.
# Every link opens a snowway.app page, never a merchant: Stay22 only turns booking links into commission links on our own
# pages (see resorts#stay), and Amazon's rules don't clearly allow its affiliate links in email.
class StormTrip
  Link = Struct.new(:label, :note, :url, keyword_init: true)

  attr_reader :resort

  # The first resort worth a trip: enough snow, and not closed for weather today by its own notice.
  def self.pick(pairs, utm:)
    resort, = pairs.find { |r, inches| inches.to_f >= Affiliate::STORM_INCHES && !r.weather_closure }
    new(resort, utm: utm) if resort
  end

  def initialize(resort, utm:)
    @resort, @utm = resort, utm
  end

  def closure = resort.weather_closure

  # The storm window from the resort's forecast (a night before the biggest day), else 2 to 5 days out.
  def checkin = storm ? storm[:checkin] : Date.current + 2
  def checkout = checkin + 3
  def dates = "#{checkin.strftime("%b %-d")} to #{checkout.strftime("%b %-d")}"

  def stay_url = Affiliate.stay_link(resort, checkin: checkin, checkout: checkout, utm: "#{@utm}&utm_content=rooms")

  # Everything after the room, in the order people book it.
  def links
    [ flights, tickets, gear ].compact
  end

  private

  def storm
    @storm ||= Affiliate.storm(ResortSummary.new(resort))
  end

  def flights
    code = resort.nearest_airport_code.presence or return
    Link.new(label: "Flights to #{code}", note: "for the same dates",
             url: Affiliate.stay_link(resort, checkin: checkin, checkout: checkout, utm: "#{@utm}&utm_content=flights"))
  end

  def tickets
    return unless LiftTickets.for(resort)
    Link.new(label: "Lift tickets", note: "prices and ways to save", url: page("/resorts/#{resort.slug}/lift-tickets", "tickets"))
  end

  def gear
    _, slug = GearPicks.warm.guide
    Link.new(label: "Warm gear", note: "heated socks and more reviewers like", url: page("/guides/#{slug}", "gear"))
  end

  def page(path, content) = "https://snowway.app#{path}?#{@utm}&utm_content=#{content}"
end
