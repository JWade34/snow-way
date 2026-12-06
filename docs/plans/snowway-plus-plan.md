# SnowWay Plus: plan (draft 2 for Justin, 2026-12-05)

Facts and sources are in `subscription-research.md` next to this file. Prices below are proposals, not decisions.

## The finding that changes the plan

Slopes, the market leader, gives away unlimited tracking, live friend locations, key stats and season overviews.
It charges $34.99 a year for 3D maps, replays and per-run analytics. So a paid plan built on "a tracker" or "a crew
map" would be weaker than the leader's free tier. Ski Tracks moved free stats behind a paywall and its top reviews
call it a shakedown. Two rules follow:

1. Never put anything that's free today behind the paywall.
2. Charge for what only SnowWay has: the forecast, the storm timing and the crew.

## Direction (Justin, 12/5): heavily data-driven, for Whoop and Strava people

Tracking is free. The upgrade is depth: history, body data and insights only SnowWay can make, because only
SnowWay has the snow. Forecast power-ups ride along in Plus. The rule: charge for depth and history, never for
tracking itself (Apple's own Workout app already saves ski days to Health for free).

## Positioning (Justin, 12/5)

Once tracking is built, don't hold back: data and GPS tracking are how SnowWay stands apart. Two audiences:

1. **Families planning trips:** where the snow is, when to go, where to stay, the whole crew on one plan.
2. **Health-conscious mountain athletes:** ski, snowboard, cross-country ski, and mountain or road bike (we already
   have 77 bike parks). Tracking, heart rate and effort, recovery, Strava, and insights joined with the snow.

## Affiliates (all must keep earning)

- Lodging stays on snowway.app's dated stay pages: Stay22 only turns Booking.com and Vrbo links into commission links on
  our own pages, so the app opens those pages with the in-app skin instead of linking to partners directly.
- Amazon gear links are untouched by the app skin.
- **Airbnb (checked 12/5 on Airbnb's own help pages):** no open affiliate program. It's for select publishers,
  influencers and bloggers in select markets; the publisher program isn't taking applications. The only path is to
  apply to the Airbnb Demand Program as a blogger with snowway.app. Until then Vrbo (through Stay22) is the rental
  option.

## What stays free (forever)

- Every forecast and ranking, the snow map, Near me, crews and Plan, the Thursday report, widgets, the Watch app.
- Powder alerts for a few resorts and the storm countdown for one resort.
- **Tracking** (next season): today's runs, vertical, top speed, saving each day to Apple Health, the live crew map.

## What SnowWay Plus adds

**The data upgrade (next season, with the tracker):**
1. **Full history and replays.** Every past day, run by run on the map. Compare days and seasons.
2. **Body data per run.** Heart rate and effort on each run from the Watch. Recovery and HRV read from Apple Health,
   where Whoop and Garmin users usually send their data (confirm each app writes there before we build).
3. **Strava auto-upload.** Each ski day posts to Strava (check Strava's current API terms and upload limits first).
4. **Insights joined with the snow.** "Deepest day: 14 inches at Alta." "You ride faster on groomer days."
   "Your vertical vs this season's snowfall." These also make the best share cards.

**Forecast power-ups (ship first, mid-season, no tracker needed):**
5. Unlimited alerts, your own threshold ("tell me at 8 inches"), "anywhere on my pass within a 6-hour drive", and
   a 5 AM overnight-total alert on powder mornings.
6. Storm countdowns for every resort you follow, and the deeper forecast (hourly, mid vs summit every day, powder
   odds past 14 days).
7. Crew Plus: one dated lodging page for the whole crew, everyone's alerts on one storm, crew trip history.

## Decisions, 12/6 (Justin)

- **Crews stay free to see.** Everyone in a crew sees the plan, who's going, the crew's resorts and the social feed.
  Plus is "one pays, the crew benefits": if any member has Plus, the crew gets the crew Plus features (one lodging page,
  everyone's alerts on one storm, trip history, crew season stats). The organizer is the one who pays; everyone else
  sees it and wants it for themselves.
- **Apple Health connects from the start**, from the Profile screen (never during setup), with a "Continue" screen
  before Apple's prompt. Read-only at first: ski workouts the Apple Watch already saves (check exactly what the Workout
  app's downhill snow sports workout records before building), heart rate, and HRV and sleep for recovery.
  - **Free:** your ski days this season, each matched with the snow that day ("4 days. Best: Alta, 14 inches new").
  - **Plus:** heart rate and effort per day, recovery the morning after, season vs season, insights joined with the
    snow, and later per-run detail from our own tracker. Locked cards show a blurred preview built from the person's
    real data, with one line saying what it is, and open the Plus sheet when tapped.
  - Health data stays on the phone, never goes to PostHog, email or ads (guideline 5.1.3). The privacy label adds
    Health and Fitness.
- **Profile with photo and gear closet** is free (it makes crews feel personal). Season stats live there.
- **Profile ideas (Justin, 12/6):** your photo at the top right of Powder opens your profile. Settings, integrations
  (Apple Health, Strava, home airport, pass, notifications) and Plus live behind it. Crew members can see each other's
  profiles (only inside a crew): photo, pass, home mountain, gear closet, days this season, best powder day. Make it
  engaging, like a trading card for skiers. Sharing gear closets inside a crew is a good start (what everyone rides,
  "who has a spare pair of goggles").

## Plus value grows with the tracker (Justin, 12/6: "make it worth it")
Free keeps everything it has today (taking things away from free users is what sinks rival apps' reviews). Plus gets
much bigger as 2.1 lands, in this order:
1. Tracker depth: every ski day saved (free keeps today and this week), run by run with lift and run names, replays
   on the 3D map, season stats and season vs season.
2. Body data: heart rate and effort per run, recovery the morning after (Apple Health, Watch).
3. Strava auto-upload, GPX export of any day.
4. Crew Plus: the crew's live map history, the crew day recap and season board.
5. Forecast and alerts (live now): every resort, own inches, the 5 AM call, 14 days hour by hour.
The free vs Plus table adds each row as it ships.

## Price and offers

| Option | Price | Notes |
|---|---|---|
| Monthly | $1.99 | Keeps the "cheap and easy" promise. |
| Annual | $14.99 | The default and the one we highlight (about 37% less than monthly). Most people should pick this. |
| Founding lifetime | $39.99 | Launch season only, with a real end date shown on the paywall (for example "until Jan 31"). Pulled by hand on that date; App Store Connect can't cap it. |

- **Free trial:** 14 days on the annual. Longer trials convert better in the research (17 to 32 days: 42.5% median),
  but a ski season is short, so 14 days is the middle ground. Worth testing 30 days in a later season.
- **First crews free for a year (Justin, 12/5):** offer codes to the crews already using the app, for feedback.
- **No public 50% sales.** Use Apple's quieter tools instead: win-back offers (iOS 18+) in November for people who
  canceled in spring, offer codes for shops, friends and creators, and promotional offers for crew leaders.
- **Money:** under the Small Business Program we keep 85% from the first payment, about $1.69 of $1.99.
  A web checkout isn't worth building at this price yet.

## How it's built

- **StoreKit 2.** One subscription group (monthly and annual) shown with Apple's `SubscriptionStoreView`, plus the
  lifetime as a separate non-consumable next to it. Apple allows this.
- **The paywall must show** the plan name, length and price, and links to the privacy policy and terms. It opens
  from the place a person hits a Plus feature ("Add a 4th resort alert"), never as a pop-up on launch.
- **The server knows who's Plus** (for alert limits and thresholds): App Store Server Notifications v2 to snowway.app,
  matched to the phone's alert token with an app account token. No accounts or passwords.
- **Watch and Family:** a purchase on the iPhone unlocks the Watch app. Turn on Family Sharing (it helps the brand).
- **Measure everything** with the PostHog events added on 12/5: paywall_shown (and from where), trial_started,
  purchased, canceled, win_back_redeemed.
- **Privacy:** Health data never feeds marketing, email or ads (guideline 5.1.3).

## Timeline

1. **Now:** 2.0 ships free, with the new tracking and email signup, so we learn what people use.
2. **2.1, mid-season (around February):** SnowWay Plus with the forecast power-ups (5 to 7), the paywall, the
   founding lifetime and the 14-day trial. That's the first real test of whether people pay.
3. **Next season (fall 2027):** free tracking with Apple Health, and the Plus data upgrade (1 to 4). The tracker needs real days on the mountain to test, and the Apple Watch SE's battery (about 7 hours of
   workout tracking) means battery work. Win-back offers go out in November.

## Decisions for Justin

1. Free tracking and Health, Plus for history, body data, Strava and snow insights, with forecast power-ups first:
   right split?
2. Prices: $1.99 a month, $14.99 a year, $39.99 founding lifetime?
3. Trial: 14 days on the annual?
4. Ship Plus in 2.1 mid-season, or wait for the tracker next season?
