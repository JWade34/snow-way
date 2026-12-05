# SnowWay Plus: plan (draft for Justin, 2026-12-05)

Facts and sources are in `subscription-research.md` next to this file. Prices below are proposals, not decisions.

## The finding that changes the plan

Slopes, the market leader, gives away unlimited tracking, live friend locations, key stats and season overviews.
It charges $34.99 a year for 3D maps, replays and per-run analytics. So a paid plan built on "a tracker" or "a crew
map" would be weaker than the leader's free tier. Ski Tracks moved free stats behind a paywall and its top reviews
call it a shakedown. Two rules follow:

1. Never put anything that's free today behind the paywall.
2. Charge for what only SnowWay has: the forecast, the storm timing and the crew.

## What stays free (forever)

Every forecast and ranking, the snow map, Near me, crews and Plan, powder alerts for a few resorts, the Thursday
report, widgets, the Watch app, the storm countdown for one resort, and (when built) basic tracking with Apple
Health sync. Free is what drives search, signups and affiliate clicks.

## What SnowWay Plus adds (the forecast moat)

Ship in this order. Each is small to build because the data already exists.

1. **Unlimited and smarter alerts.** Alerts for any number of resorts, your own threshold ("tell me at 8 inches"),
   "anywhere on my pass within a 6-hour drive", and a 5 AM overnight-total alert on powder mornings.
2. **Storm countdowns for every resort you follow** on the Lock Screen and Dynamic Island (free gets one).
3. **Deeper forecast.** Hourly snow and wind for 7 days, mid vs summit for every day, and powder-day odds past 14
   days for trip planning.
4. **Crew Plus.** Lodging for the whole crew on one dated page, everyone's alerts on one storm, crew trip history.
5. **Later, with the tracker (next season):** stats tied to the snow ("your deepest day: 14 inches at Alta"),
   season recap cards to share, and crew-wide totals. Basic tracking and Health stay free.

## Price and offers

| Option | Price | Notes |
|---|---|---|
| Monthly | $1.99 | Keeps the "cheap and easy" promise. |
| Annual | $14.99 | The default and the one we highlight (about 37% less than monthly). Most people should pick this. |
| Founding lifetime | $39.99 | Launch season only, with a real end date shown on the paywall (for example "until Jan 31"). Pulled by hand on that date; App Store Connect can't cap it. |

- **Free trial:** 14 days on the annual. Longer trials convert better in the research (17 to 32 days: 42.5% median),
  but a ski season is short, so 14 days is the middle ground. Worth testing 30 days in a later season.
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
2. **2.1, mid-season (around February):** SnowWay Plus with items 1 to 3, the paywall, the founding lifetime and
   the 14-day trial. That's the first real test of whether people pay.
3. **Next season (fall 2027):** the tracker (free basic tracking and Health, Plus recap and snow-tied stats) and Crew
   Plus. The tracker needs real days on the mountain to test, and the Apple Watch SE's battery (about 7 hours of
   workout tracking) means battery work. Win-back offers go out in November.

## Decisions for Justin

1. Is the forecast-moat Plus (alerts, countdowns, deeper forecast, crew) the right paid hook, given Slopes' free
   tier?
2. Prices: $1.99 a month, $14.99 a year, $39.99 founding lifetime?
3. Trial: 14 days on the annual?
4. Ship Plus in 2.1 mid-season, or wait for the tracker next season?
