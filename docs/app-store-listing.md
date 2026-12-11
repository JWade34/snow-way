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
  6. Send your day to the group chat (share card)  7. Plan the ski trip with friends (the crew's trip card)
  8. Your whole season in one place (logbook)  9. Pick the best weekend to go.
- iPad 13" (`ios2-ipad-13-*`, 2064x2752) and Duo inner (`ios2-duo-inner-*`), 8 each: powder (split view), trail map
  day, alert, share card, crew (two columns), season (two columns), near me (split view), plan. No live tracker on iPad.

**Subtitle** (30 max): keep `Snow Report & Powder Alerts` (live). Justin, 12/5: "for your pass" would turn away skiers
without a pass. The current line is for everyone and holds the two strongest search phrases. The screenshots carry the pitch.

**Keywords:** the 1.0.3 string above stands.

**Promotional text** (170 max, no review needed; 161 chars, saved on the 2.1 page 12/11):
> Plan ski trips with your crew, family or friends. Get a powder alert when a big storm lines up, then track every run, your vertical and top speed at 365 resorts.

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

**For 2.1 (J OK 12/8): the tracker goes into the subtitle.** 2.0's headline feature is ski day tracking, but
"tracker" was in neither field.
- Subtitle (30 max): `Report, Tracker & Trip Planner` (30), saved 12/11. With the title it makes snow report, ski report, ski tracker and ski trip planner, without repeating title words. Why: docs/aso-keyword-research-2026-12.md.
- Keywords (100 max): `epic,ikon,pass,resort,powder,alerts,snowboard,colorado,utah,tahoe,crew,friends,vertical,map,log,gps` (99), saved 12/11.
  "powder" and "alerts" move here from the old subtitle; adds vertical; drops conditions and snowfall to fit.
  Apple combines words across the name, subtitle and keywords, so "ikon pass", "powder alerts" and "ski tracker" all match.
  Paste both on the 2.1 version page before Submit.

**Keywords** (100 max, commas, no spaces; check the count in App Store Connect):
- Live in 1.0.2: `resort,conditions,weather,snowboard,totals,storm,mountain,widget,crew,trip,near,snowfall,skiing,lift`
- **For 1.0.3 (99 characters):** `epic,ikon,indy,pass,resort,conditions,snowboard,snowfall,storm,colorado,utah,tahoe,crew,trip,skiing`
  Adds the pass names (so the Ikon and Epic custom product pages can get their own keywords) and the three biggest US
  ski regions (for regional custom pages later). Drops "weather" (the category already counts), and the
  lower-intent mountain, widget, totals, near and lift.
(Leave out competitor names such as OpenSnow; Apple can reject them. Epic, Ikon and Indy are pass names the app
really filters by, and were approved in 1.0.)

**Description** (2.0, written 2026-12-07; paste the whole thing in App Store Connect):
> Find the ski resort getting the most snow, on your pass, then track every run when you get there. SnowWay ranks 365 ski resorts by the next 7 days of forecast snow and backs it with 10 winters of measured snow data. No account needed.
>
> TRACK YOUR SKI DAY
> • Tap Start and put your phone away. SnowWay counts your runs, lifts, vertical and top speed
> • Your route on the resort's trail map, each run named by trail, and the lift you took
> • Live on your Lock Screen and Dynamic Island. Start from Control Center, the Action button or Siri
> • Saves each day to Apple Health as a workout with its route
> • Send a picture of your day to the group chat
>
> POWDER ALERTS
> • A notification when a big storm lines up at your resort, with a forecast picture
> • Big storms (18"+) break through Focus so you don't miss them
>
> YOUR PASS, YOUR CREW
> • Pick Epic, Ikon, Indy or Mountain Collective and see the powder you can ski first
> • Ski trips with friends: one link for the group chat with where you're going, the snow for your dates and who's in. Then a leaderboard of everyone's days and vertical
> • Tag the friends you rode with, even if they're not on SnowWay yet
>
> PLAN THE TRIP
> • 7 and 14-day snow forecasts, summit totals and hour-by-hour weather for every resort
> • Pick your dates and see where the snow will be
> • Resorts near you, or near any ski town you're heading to
>
> AT A GLANCE
> • Home Screen and Lock Screen widgets, including your season
> • Apple Watch app and watch face complication
> • Made for iPad, with the list and the forecast side by side
>
> SNOWWAY PLUS
> The forecasts, alerts for 3 resorts, crews and ski day tracking are free. Plus adds alerts for every resort, 14 days hour by hour, the 5 AM overnight snow total and every season in your logbook (free keeps your last 7 ski days).
> • Yearly: auto-renewing subscription with a free trial for new subscribers
> • Trip Pass: 7 days of Plus, does not renew
> • Founding lifetime: one payment
> Payment is charged to your Apple ID. The yearly plan renews unless you turn off auto-renew at least 24 hours before the end of the period. Manage or cancel in Settings > your name > Subscriptions.
>
> Terms of Use: https://snowway.app/terms
> Privacy Policy: https://snowway.app/privacy
>
> Forecasts come from weather models and change, especially beyond a few days. Always check the resort's own snow report before you drive.

**Category:** Weather (primary), Sports (secondary).
**Age rating:** 13+ (No or None everywhere except "Infrequent" alcohol references, for the "Buy the après round" tip).
**Price:** Free, with In-App Purchases (SnowWay Plus: `app.snowway.plus.annual`, `app.snowway.plus.trippass`, `app.snowway.plus.lifetime`).
**License Agreement:** Apple's standard EULA (leave the default). Our terms add to it and are linked in the description.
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
> - Track your ski day: runs, lifts, vertical and top speed, your route on the trail map, live on your Lock Screen, saved to Apple Health.
> - Send a picture of your day to the group chat, and tag who you rode with.
> - Your season: every day and every mountain, plus a My Season widget.
> - Crews are built around your trip: where, when, the snow for your dates, who's in, places to stay, and a trip leaderboard after.
> - Hour-by-hour forecasts at mid-mountain and the summit, and storm alerts that tell you first.
> - Plan a trip: pick your dates and see where the snow will be.
> - SnowWay Plus: alerts for every resort, 14 days hour by hour, the overnight total and every season. Try it for a week with a Trip Pass.
> - Made for iPad.

### What's New in 2.1 (paste into "What's New in This Version"; written 2026-12-11 from the 2.1 commits)
> - Milestones on your ski days: your first day, day 10, big vertical marks and your fastest day yet, on the day and its share picture.
> - Trip recap for the group chat: the resort, your dates, the vertical you skied together and the leaderboard.
> - Plan a trip here: one tap on any resort opens the planner with it, ready for your dates.
> - Alerts: tap a powder alert to open that resort, and delete or clear old alerts.
> - The Powder list now refreshes on its own every time you open the app.
> - A quicker welcome that shows the snowiest resort on your pass.

**2.1 checklist for the version page:** subtitle `Report, Tracker & Trip Planner` and the 99-character keyword string above
(J OK 12/8), this What's New, description and review notes unchanged (no new permissions or products in 2.1).

### App Review notes (paste into "Notes" in App Store Connect)
> SnowWay needs no account. Everything works without signing in.
>
> SKI DAY TRACKER (Track tab): tap "Start ski day". A screen with one Continue button explains the next requests, then iOS asks for location (When In Use), Motion and Apple Health. Recording only runs between Start and End day. The "location" background mode keeps recording while the phone is in a pocket with the screen off during a day the person started; iOS shows the location indicator the whole time. Runs are counted only from downhill movement on a mountain, so indoors the day records time and distance but no runs. Tap "End day" to see the summary, the share picture and the Apple Health save.
> APPLE HEALTH: write only. Each day is saved as a Downhill Skiing or Snowboarding workout with its route and ski distance. The app reads no Health data. Health data never leaves the device.
> CONTACTS: "Add who you rode with" uses Apple's contact picker (no Contacts permission). Only the first name is sent to our server; the phone number only fills in the Messages recipient.
> SNOWWAY PLUS (in-app purchase): tap the profile picture (top right of any tab), then See Plus. Products: yearly with a 1-week free trial (app.snowway.plus.annual), Trip Pass, 7 days, non-renewing (app.snowway.plus.trippass), founding lifetime (app.snowway.plus.lifetime). Restore Purchases is on the Plus screen and in the profile. Plus unlocks: alerts for more than 3 resorts, 14 days hour by hour (free shows 3), the 5 AM overnight total, and ski days older than the last 7.
> NO OTHER PAYMENTS: the app has no tip jar or outside payment links. Pages from snowway.app shown in the app hide them.
> NOTIFICATIONS: open any resort and tap "Get <resort> powder alerts". A welcome notification arrives right away.
> CREWS: Crew tab > Start a crew. Pick a resort and turn on "We know our dates" to make the crew's trip, then share the link. Day totals (never the route) are shared with your crews; Profile > Settings > "Share ski days with my crews" turns it off.
> ALSO: widgets (Powder Now, My Resort, My Season), Control Center "Start ski day", Siri ("Where's the powder in SnowWay?"), Live Activities, Apple Watch app (snowiest resorts this week), iPad split view.
> Location is optional. Near me works without it (pick a ski town or resort, top right).

### App Privacy ("nutrition label") for 2.0 (updated 2026-12-07)
Tracking: **No** for every type (nothing is combined with other companies' data for ads; no ad SDKs).
All types below: **Linked to the user** (since 12/4 analytics joins one profile once someone gives an email).
- Contact Info > **Email Address**: App Functionality, Developer's Advertising or Marketing, Analytics.
- Contact Info > **Name** (the first name you type for crews and "rode with"): App Functionality.
- Health & Fitness > **Fitness** (ski day totals sent to your crews: resort, date, vertical, runs, top speed): App Functionality.
- Location > **Coarse Location**: Analytics (published that way 12/7; the app sends no stored location for features). (Precise location for Near me and finding the resort is used in the request and not stored or logged, so Apple doesn't count it as collected.)
- Purchases > **Purchase History** (Apple's subscription notices, tied to a random app ID): App Functionality, Analytics.
- User Content > **Other User Content** (crew names, friends' first names on tags): App Functionality.
- Identifiers > **Device ID** (random install ID for analytics and purchases): App Functionality, Analytics.
- Usage Data > **Product Interaction**: Analytics.
Not collected: Health (Apple Health data stays on the device), Photos (profile photo stays on the device), Contacts
(only a first name the person picks, counted under Name/Other User Content), Precise Location, Financial Info (Apple handles payment).

## Assets

In `docs/store-assets/`:
- `play-icon-512.png`: 512x512 icon
- `play-feature-graphic.png`: 1024x500 feature graphic
- `app/ios-6.9-*.png`: 8 framed iPhone screenshots for the App Store (1320x2868, 6.9" display size)
- `app/play-phone-*.png`: 5 framed phone screenshots for Google Play (1080x1920; no Siri, Watch or iPhone widgets)
- `app/play2/play2-phone-*.png`: 8 framed phone screenshots for the native Android 2.0 on Google Play (1080x1920), made
  2026-12-09 with `ANDROID=1 node script/store_shots/native_frames.cjs <raw> docs/store-assets/app/play2`. Raw screens from
  the emulator (Powder and Plan live from production, the Track day a debug replay at Alta, the crew a local demo crew).
  Order: hero, powder, live tracker, day, resort, share card, crew, plan. Uploaded with 2.0.0 on 2026-12-09, with a new
  short description ("Snow forecasts for 365 ski resorts, a ski tracker and trips with your crew.") and the iPhone 2.0
  description adapted for Android (no Watch, Health, Siri or Lock Screen lines; Google Play billing wording).

## Google Play custom store listings (made 2026-12-09)

Play Console > Grow users > Store listings. Each one copies the default listing, with its own short description and
screenshot order. Each targets Play search keywords and shows to 50% of those searchers, so Play compares it with the
default listing. Play has no link-only audience (the only other choice, Ads traffic, needs Google Ads), so the site
can't point at a specific listing the way it does with the App Store's ppid links.

- **Ski Crews:** "Plan ski trips with your crew. See who's going and where the snow is best." Screens: crew, plan, then
  the rest. Keywords: ski trip planner, ski group app, ski trip app, ski crew, ski friends, group ski trip, ski trip with
  friends, ski buddies, find friends skiing.
- **Ski Tracker:** "Ski tracker: runs, vertical and top speed, live in your notifications. Free." Screens: live, day,
  card, then the rest. Keywords: ski tracker, ski tracking app, ski tracker app, track skiing, ski stats, ski vertical
  tracker, ski gps tracker, snowboard tracker, ski run tracker, ski day tracker.
- **Powder Alerts:** "Powder alerts and 7-day snow forecasts for 365 ski resorts. Free." Screens: powder, resort, then
  the rest. Keywords: powder alerts, powder alert, snow alerts, ski snow forecast, ski forecast, snow forecast, ski
  resort snow report, snow report, powder forecast, ski conditions, ski resort forecast, snowfall forecast.

Check the Visitors and Conversion rate columns on the Store listings page after a few weeks. Keep the winner's text and
screenshot order, and try it on the default listing.
