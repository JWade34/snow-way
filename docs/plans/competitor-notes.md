# Competitor notes: Slopes and OnTheSnow (from Justin's screenshots, 12/6/2026)

## Slopes (the tracker people pay for)
- **Record is always one tap away:** a big round button next to the tab bar on every screen.
- **Logbook:** lifetime totals (days, vertical), each season grouped with its own totals, a map of states and resorts
  you've skied with pins, and "Upcoming: Add your next trip" at the top.
- **Day screen:** a full-screen map with a sheet over it. Buttons for Replay, Compare and AR. A top row: runs, vertical,
  distance, total time. Tiles: top speed, tallest run, peak altitude, longest run. A timeline bar of the day
  (riding red, lift gray, rest dark) with minutes in each. "Tracked on iPhone".
- **Paywall on your own data:** the runs table is shown blurred with "Try Slopes Plus" over it.
- **Rode With:** tag friends with a link or QR code. Auto-tagging when a friend saves a day at the same place and time.
  "Compare Runs". A friends leaderboard (days on mountain, total vertical) for the season.
- **Pricing:** Plus $34.99/yr with 7 days free. Explore $79.99/yr (terrain overlays, personal heatmap, route planner).
  Family plan $59.99/yr for 6. Day Pass $3.99 that "auto-activates when you record". Testimonials on the paywall.
- **Guide tab:** favorite resorts with an 8-day snow chart plus temperature and wind icons (thinner than ours).
- **Sponsor challenge** in the logbook (Insta360 vertical challenge).
- Maps are Mapbox with their own hand-made topo resort maps, offline maps, 3D.

## OnTheSnow (the default)
- **The moat is reported data:** 24-hour snow, base depth, open lifts (6/25), and a 5-day bar chart where past days
  are reported snow (blue) and coming days are forecast (orange). Lists: Nearby, Most Reported Snowfall, Forecasted Snow.
- SkiGPT: a chat on their live data, with cards like "Biggest storm: 28 in, Brighton, last 3 days".
- Daily news ("Snow Before You Go"), user snow photos (camera button), an App Tracking Transparency prompt.
- Justin doesn't like how it works; it wins on coverage and being first.

## What SnowWay should take, in order
1. Day screen like Slopes: tallest run, peak altitude, longest run, the day timeline bar, a bigger map.
2. Season logbook: lifetime and season totals, a map of where you've skied, "Upcoming" from Plan trips.
3. Crews as "rode with": auto-tag crew members at the same resort the same day, and a crew leaderboard. Free:
   it spreads the app.
4. Record button reachable from every tab (and the Live Activity we already have).
5. Pricing: turn on Family Sharing for Plus (an App Store Connect switch), and add a Day Pass for one-trip skiers.
   We stay far cheaper than Slopes. Testimonials only once real reviews exist.
6. Reported conditions (24-hour snow, base, lifts open) next to our forecast: the OnTheSnow gap. Needs a sourced,
   permitted data plan before building.
7. Later: Replay, Compare runs with a crew member, heatmap of everywhere you've skied.
Skip: AR, route planner, terrain overlays, a chat bot, the tracking prompt.

## My Epic (Vail's app, Justin's screenshots 12/7/2026)
- **Onboarding:** the motion permission first with no context, then a sign-in wall ("Continue as a guest" is small),
  then a resort-logo grid ("Select your favorite resorts"), then one screen per ask: a notifications mock-up ("Never
  miss an update or a powder day"), location with a crew map and vertical bars ("Find your crew. Track your day."),
  Mobile Pass, then a Bluetooth prompt. Each screen shows what you get before the ask; Skip on every one.
- **Their moat is the lift scan:** stats fill in with no tracking at all (lifetime 285,382 ft, 221 lifts ridden, 24
  days, most visited), because every gate scan is logged. GPS tracking is extra, and its day map is a straight line.
- **Stats:** Day / Season / Lifetime. One bar per day colored by resort with its logo. A lifetime map of resort pins.
- **Find your crew:** friends' live spots on the trail map ("2 min" away). Home: "Good Morning, Justin", Start Tracking,
  cams, buy a pass, ski school, rentals.
- **Where SnowWay wins:** every resort and every pass (Epic covers only Vail's mountains), no account, real snow
  forecasts (theirs: 3 in last 24 hr), crews across Epic and Ikon friends, named runs on a real trail map, the website.
- **Take (small):** a picture of what you get on each permission screen; per-day bars colored by resort in the
  logbook; lifts ridden in the lifetime card; "pick your home mountain" in onboarding.
- **Later, maybe Plus:** live crew locations on the mountain (opt-in, today only, privacy first).
- **Skip:** the sign-in wall, a cold system prompt before any context, Bluetooth, pass sales.

## Who else we compete with (keep an eye on, don't copy everything)
- Slopes (tracking + Plus), OnTheSnow (reported conditions), OpenSnow (forecasters), My Epic and the Ikon Pass app
  (pass holders, lift-scan stats), Strava (challenges, social feed), Ski Tracks (simple paid tracker), Carv (ski coach
  hardware), Snocru (social tracking).
- Challenges like Strava ("100K vertical in December", "5 mountains this season", crew vs crew): later, once enough
  people track. Justin, 12/7: don't overload the app now.
