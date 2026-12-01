# Trip planner v1 (Plan tab)

Approved by Justin 2026-12-01. Design: canvas "SnowWay Trip Planner sketch", page "Simple version"
(https://claude.ai/artifact/YY5bPft8XwGT35JJHS15VB). Website only, so it ships without App Store review.

## The flow
1. Plan tab (`/guides` in the app, `/plan` on the web): your trips, "Plan a new trip", then guides grouped
   (Pick where, Save money, What to bring, First trip).
2. `/plan`: the shortlist. Chips for dates (this weekend, next weekend, holiday weekends, pick dates), crew and
   "from" airport, prefilled from this phone (saved pass, crews, last airport). Top pick card + 2 more.
   "Send to the crew" creates the trip and opens the share sheet.
3. `/trip/:token`: one page for everyone. Hero (resort, dates, snow for the dates, countdown), who's in,
   ONE next-step button (host), one-tap "I'm in" bar (friend, name and pass prefilled), Places to stay sized to
   the crew, flights from each member's airport, Add to calendar (.ics).

## Data honesty (CLAUDE.md: facts only from sources)
- Trip starts within 14 days: rank and show the live forecast total for the trip dates (snow_forecasts, 16-day
  horizon), labeled "forecast".
- Further out: NO inch totals. Rank by measured powder-day odds for that month (PowderOdds.best: SNOTEL or NOAA
  stations), shown as "Powder days in January: 41%". Resorts without measured odds rank after, showing the sourced
  average yearly snowfall (AverageSnowfall) if we have it, else nothing. The page says when the live forecast starts.

## Model
- `trips`: token (8, like crews), crew_id (required; a trip always belongs to a crew), resort_id, starts_on,
  ends_on, created_by_id (crew_member), timestamps. A crew has many trips.
- `trip_rsvps`: trip_id, crew_member_id, status (in, maybe, out). Unique per member.
- `crew_members.home_airport` (3-letter IATA, optional): used for per-member flight links.
- Joining a trip from its link = joining the crew (existing join flow, cookie per crew) + RSVP "in".

## Affiliate links (only partners we already have, all via Stay22 conversion)
- Lodging sized to the crew: Vrbo and Booking with trip dates and adults = members in (min 2).
- Flights: Kayak `/flights/<FROM>-<TO>/<out>/<back>` from the member's home airport to the resort's nearest airport.
- Packing "missing items" bundle: stage 2 (packing list), not v1.

## Alerts (crew push subscriptions already exist)
- Friend joined the trip, forecast moved 3"+ for the dates (once the trip is within 14 days), 7 days to go.
  Max one trip alert per day, except storm news. Each also lands in the Alerts inbox (AppNotification).

## Stages (each its own commit, tests + bin/ux-check before push)
1. Model + migrations + Trip page (read-only) + join/RSVP. Tests.
2. `/plan` shortlist + "Send to the crew" (creates trip, share sheet, nudge texts).
3. Plan tab home (trips + planner entry + grouped guides).
4. Affiliate blocks (lodging sized to crew, per-member flights, .ics).
5. Trip alerts job.
Later: combined where/when poll, packing list, recap card, lock-screen Live Activity and widget (app 1.0.3).
