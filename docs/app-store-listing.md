# SnowWay app store listings

Copy, form answers and assets for Google Play and the Apple App Store. Written 2026-11-26 from what the
site actually collects (see /privacy). Change the answers here if the site starts collecting something new.

## Shared basics

- **App name:** SnowWay: Ski Snow Forecasts (27 characters; live 1.0 still says "Snow Way: Ski Snow Forecasts" until version 1.0.1; Play and Apple allow 30)
- **Developer / seller:** Fast City LLC
- **Category:** Weather (Play and Apple). Second choice on Apple: Sports.
- **Price:** Free. No in-app purchases.
- **Website:** https://snowway.app
- **Privacy policy:** https://snowway.app/privacy
- **Support URL (Apple):** https://snowway.app/about
- **Contact email:** Justin to choose (shown publicly on the listing).
- **Android package name:** `app.snowway` (already set in `/.well-known/assetlinks.json`)
- **iOS bundle ID (later):** `app.snowway`

## Google Play listing

**Short description** (80 max):
> Ski resorts ranked by the next 7 days of snow. Forecasts and powder alerts.

**Full description** (4,000 max):
> Find the ski resort getting the most snow, on your pass. SnowWay ranks 365 ski resorts by the next 7 days of forecast snow and backs it with 10 winters of measured snow data. Free, no account.
>
> WHAT YOU GET
> • Powder rankings: every resort ranked by forecast snow, updated through the day
> • 7-day and 14-day snow forecasts for each resort, base and summit
> • Powder alerts: a notification when a big storm lines up at your resort, with a forecast picture and a Places to stay button
> • Pass filters: pick Epic, Ikon, Indy or Mountain Collective and see the powder you can ski first
> • Ski crews: one link for the group chat. Everyone adds their pass and sees where you can all ski
> • Where it's snowing right now, and a weekly powder report
> • Ikon vs Epic: which pass's resorts are getting more snow
> • Lift ticket prices, where to stay, and how to get there for popular resorts
> • Powder odds: the months each resort gets new snow most often, from USDA snow station data
>
> FREE, NO ACCOUNT
> Every forecast and guide is free. There's no account to make. Turn on powder alerts with one tap.
>
> WORKS ON THE MOUNTAIN
> If you lose signal on the chairlift, SnowWay shows a no-signal page instead of an error.
>
> Forecasts come from weather models and change, especially beyond a few days. Always check the resort's own snow report before you drive.

**Tags / category:** Weather. Add tags: Skiing, Snowboarding, Weather forecast.

## Google Play forms

### Data safety
Answer "Yes, we collect data". Data is encrypted in transit: **Yes**. Users can ask for deletion: **Yes** (contact on /privacy).

| Data type | Collected | Shared | Optional? | Why |
|---|---|---|---|---|
| Personal info > Email address | Yes | No | Optional | App functionality (powder alert, weekly and crew trip emails), Developer communications, Analytics (email opens and clicks, 12/4) |
| Personal info > User IDs | Yes | No | Optional | Analytics: a coded ID made from the email (no address sent to PostHog), only for people who give an email (12/4) |
| App activity > Other user-generated content | Yes | No | Optional | App functionality: crew names and first names in crews |
| App activity > App interactions (page views, taps) | Yes | No | Required | Analytics |
| App info and performance > Crash logs / Diagnostics | No | | | |
| Location > Approximate location | Yes | No | Required | Analytics (PostHog estimates it from the IP address) |
| Location > Precise location | No (used on the device only to sort nearby resorts, never sent) | | | |
| Device or other IDs | Yes | No | Required | Analytics (PostHog's anonymous browser ID) |

Notes:
- Updated 2026-12-04: email and app activity are now tied to one profile once someone gives an email (Justin approved). Google's form has no "linked" question like Apple's; the User IDs row covers it.
- Push notification addresses aren't a listed data type. They contain no personal info.
- "Shared" means sent to a third party for its own use. PostHog and Resend are service providers acting for us, which Google says is not sharing.
- Affiliate links open the store's own site; that site collects its own data under its own policy.

### Content rating (IARC questionnaire)
Category: Reference, news or educational (or Utility). Answer **No** to violence, sexuality, language,
controlled substances, gambling, sharing location with other users, and digital purchases.
Answer **Yes** to users interacting or exchanging content: crews show crew names and first names to the
other members, and Justin plans more user-to-user features (decided 2026-12-04).
Expected rating: Everyone / PEGI 3.

### Target audience
18 and over. (Choosing under-13 ages pulls in Google's Families policy, which this app doesn't need.)

### Ads
"Does your app contain ads?" **No.** SnowWay has affiliate links (Amazon, Stay22 hotel links) but no ad
network or ad SDK. If Google's reviewer disagrees, switch to Yes; it doesn't change anything else.

### App access
All functionality is available without login.

### News app / COVID / government / financial features
No to all.

## 2.0 listing (draft 2026-12-05, for Justin's OK)

Why: App Store Connect, Nov 30 to Dec 4: 419 impressions, 15 product page views (about 4%), 11 first downloads (73% of
page views). The page converts; the first glance (icon, name, subtitle, first 3 screenshots in search) is the weak spot.

**Screenshots (rebuilt 2026-12-07 with Track, the share card and the iPad split view):** `docs/store-assets/app/ios2/`.
Raw screens from `script/store_shots/native_capture.sh` (Debug build; the Track shots use a made-up demo season, the crew
shot a local demo crew, since the old production demo crew was deleted), framed by `script/store_shots/native_frames.cjs`.
Order matters: search results show the first 3.
- iPhone 6.9" (`ios2-6.9-*`, 1320x2868), 6.3" (`ios2-6.3-*`) and Duo outer (`ios2-duo-outer-*`), 9 each:
  1. Where's the powder this week?  2. Track your ski day (live tracker)  3. Every run on the trail map (day screen)
  4. See the storm before it hits  5. Know first when it dumps (lock screen alert, matches 12/7: Mt. Baker 47")
  6. Send your day to the group chat (share card)  7. Ski with your whole crew (season leaderboard)
  8. Your whole season in one place (logbook)  9. Pick the best weekend to go.
- iPad 13" (`ios2-ipad-13-*`, 2064x2752) and Duo inner (`ios2-duo-inner-*`), 8 each: powder (split view), trail map
  day, alert, share card, crew (two columns), season (two columns), near me (split view), plan. No live tracker on iPad.

**Subtitle** (30 max): keep `Snow Report & Powder Alerts` (live). Justin, 12/5: "for your pass" would turn away skiers
without a pass. The current line is for everyone and holds the two strongest search phrases. The screenshots carry the pitch.

**Keywords:** the 1.0.3 string above stands.

**Promotional text** (170 max, no review needed):
> Rebuilt for 2.0: hour-by-hour forecasts, storm alerts that tell you first, and trip planning for your whole crew. Every ski resort, ranked by the snow that's coming.

(No "free" or other price words in promo text, screenshots, name, subtitle or keywords: guideline 2.3.7.)

**Next test:** once 2.0 is live, run Product Page Optimization (Apple's A/B test) on the icon, using the alternate
icons already in the app, against the current one.

## Apple App Store

Updated 2026-12-03. Apple searches the app name, subtitle and keyword field together, so no word repeats across them,
or repeats the category (Weather). Live values checked on apps.apple.com 2026-12-03.

**App name** (30 max): SnowWay: Ski Snow Forecast (live since 1.0.1)
**Subtitle** (30 max): Snow Report & Powder Alerts (27, live)
**Promotional text** (170 max, can change anytime without review): see the Status section of
`docs/app-store-growth-plan.md` (holiday version now, MLK version from Jan 4).

**Keywords** (100 max, commas, no spaces; check the count in App Store Connect):
- Live in 1.0.2: `resort,conditions,weather,snowboard,totals,storm,mountain,widget,crew,trip,near,snowfall,skiing,lift`
- **For 1.0.3 (99 characters):** `epic,ikon,indy,pass,resort,conditions,snowboard,snowfall,storm,colorado,utah,tahoe,crew,trip,skiing`
  Adds the pass names (so the Ikon and Epic custom product pages can get their own keywords) and the three biggest US
  ski regions (for regional custom pages later). Drops "weather" (the category already counts), and the
  lower-intent mountain, widget, totals, near and lift.
(Leave out competitor names such as OpenSnow; Apple can reject them. Epic, Ikon and Indy are pass names the app
really filters by, and were approved in 1.0.)

**Description** (first line changes with 1.0.3, approved 2026-12-03; paste the whole thing in App Store Connect):
> Find the ski resort getting the most snow, on your pass. SnowWay ranks 365 ski resorts by the next 7 days of forecast snow and backs it with 10 winters of measured snow data. Free, no account.
>
> POWDER ALERTS
> • A notification when a big storm lines up at your resort, with a forecast picture and a Places to stay button
> • Big storms (18"+) break through Focus so you don't miss them
>
> YOUR PASS, YOUR CREW
> • Pick Epic, Ikon, Indy or Mountain Collective and see the powder you can ski first
> • Ski crews: one link for the group chat. Everyone adds their pass and sees where you can all ski
>
> AT A GLANCE
> • Home Screen and Lock Screen widgets, and a Control Center button
> • Siri: "Where's the powder in SnowWay?"
> • Apple Watch app and watch face complication
>
> PLAN THE TRIP
> • 7 and 14-day snow forecasts, summit totals and hourly weather for every resort
> • Resorts near you, or near any ski town you're heading to
> • Places to stay and flights for powder weeks
>
> FREE, NO ACCOUNT
> Every forecast is free. No sign-up, no paywall.
>
> Forecasts come from weather models and change, especially beyond a few days. Always check the resort's own snow report before you drive.

**Category:** Weather (primary), Sports (secondary).
**Age rating:** 13+ (No or None everywhere except "Infrequent" alcohol references, for the "Buy the après round" tip).
**Price:** Free. In-App Purchases: none.
**Copyright:** 2026 Fast City LLC.
**Support URL:** https://snowway.app/about  **Marketing URL:** https://snowway.app/app  **Privacy:** https://snowway.app/privacy

### Screenshots (docs/store-assets/app)
Upload `ios-6.3-*` (1206x2622, App Store Connect's main iPhone slot) in this order. `ios-6.9-*` are spares. Apple Watch: `watch/watch-1-powder.png`.
The first three carry most of the decision (few people scroll past them), so they lead with the biggest reasons to download.
1. `ios-6.9-1-powder`: Where's the powder this week? (home, real data)
2. `ios-6.9-2-alerts`: Powder alerts before the storm (lock screen notification)
3. `ios-6.9-3-widgets`: Snow on your Home Screen (widgets, Control Center)
4. `ios-6.9-4-crew`: Find where your crew can all ski
5. `ios-6.9-5-resort`: Every resort, every inch
6. `ios-6.9-6-siri-watch`: Ask Siri. Glance at your Watch.
7. `ios-6.9-7-trip`: Plan the trip anywhere
8. `ios-6.9-8-free`: Free. No account. No paywall.

Rebuild them with fresh numbers: `node script/store_shots/capture.cjs https://snowway.app tmp/store_shots/raw` (with
`CREW_PATH=/crew/<token>`; the old demo crew /crew/vuhjpk62 "Powder Hounds" was deleted 12/4, so make a new one first), then `node script/store_shots/frames.cjs tmp/store_shots/raw docs/store-assets/app`.
After launch, test screenshot 1 with App Store Connect's Product Page Optimization (A/B test on real traffic).

### What's New in 2.0 (paste into "What's New in This Version")
> SnowWay 2.0 is rebuilt from the ground up.
> - Hour-by-hour forecasts at mid-mountain and the summit, with the storm drawn day by day.
> - Storm alerts that tell you first when a big one lines up at your mountain.
> - Plan a trip: pick your dates and we rank the open resorts where the snow will be, closest first.
> - Near me: the deepest snow within a drive, or pick a ski town if you live far from the mountains.
> - Ski crews: one link for the group chat, then see where everyone's passes work.

### App Review notes (paste into "Notes" in App Store Connect)
> SnowWay is free and needs no account. Everything works without signing in.
> Notifications: open any resort and tap "Get <resort> powder alerts". A welcome notification arrives right away.
> Widgets: Powder Now and My Resort. Siri: "Where's the powder in SnowWay?". Apple Watch app included.
> Ski crews: tap the Crew tab, make a crew, and share the link.
> Tip jar: on the US storefront only, an optional "Buy me a hot chocolate" link opens Stripe in Safari, as allowed for US apps under guideline 3.1.1(a). It's hidden on other storefronts. It unlocks nothing in the app.
> Founding Member: on the US storefront only, an optional link opens a one-time Stripe checkout in Safari, as allowed for US apps under guideline 3.1.1(a). It's hidden on other storefronts. Today it unlocks nothing in the app; members get SnowWay Pro when it launches.
> Version 2.0 is rebuilt in SwiftUI: Powder, Near me, Crew, Plan and Alerts are native screens. Some guide and article pages still open snowway.app's own pages inside the app. Native features: notifications, widgets, Siri, Live Activities, Watch.
> Location is optional. Near me asks only after the person taps Continue, and works without it (it guesses a city from the time zone, or the person picks a ski town or resort, top right).

### App Privacy ("nutrition label")
- Contact Info > Email Address: collected, linked to the user (it is their email), not used for tracking. Purpose: App Functionality.
- Usage Data > Product Interaction: collected, not linked to identity, not used for tracking. Purpose: Analytics.
- Identifiers > Device ID: collected, not linked, not for tracking. Purpose: Analytics.
- Location > Coarse Location: collected, not linked, not for tracking. Purposes: App Functionality (Near me distances, and Plan
  sends a rounded location, about 7 miles, so equal-snow resorts rank closest first) and Analytics.
- Tracking: **No.** (No data is combined with other companies' data for ads.)

## Assets

In `docs/store-assets/`:
- `play-icon-512.png`: 512x512 icon
- `play-feature-graphic.png`: 1024x500 feature graphic
- `app/ios-6.9-*.png`: 8 framed iPhone screenshots for the App Store (1320x2868, 6.9" display size)
- `app/play-phone-*.png`: 5 framed phone screenshots for Google Play (1080x1920; no Siri, Watch or iPhone widgets)
