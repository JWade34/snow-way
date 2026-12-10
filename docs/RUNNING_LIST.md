# SnowWay running list: everything we should do

**Updated 2026-12-10.** One list for the season, in priority order. Claude updates it after every session.
Owner: **J** = Justin, **C** = Claude. Step-by-step instructions for Justin's items stay in `docs/JUSTIN_TODO.md`.
The why behind most items: `docs/marketing/2026-12-growth-plan.md`.

Goal this season: paying users (Founding members) and affiliate revenue, on top of search traffic and alert signups.

**Focus from 12/8 (J): all effort on growth** (search and AI traffic, app installs, signups, crews spreading). Parked: Stripe web checkout for Plus (A5b; revisit at about 100+ Plus sales a month) and any desktop app (the website covers desktop).

## Now (this week)

| # | What | Owner | Status |
|---|---|---|---|
| 0 | **Growth lead agent (approved 12/8, live).** Owns the 1,000-people-by-12/31 goal (docs/marketing/goals.yml, 97 on 12/8). Runs every morning 6:30 on Justin's Mac (bin/growth-lead, launchd), review runs Mon and Thu. Runbook: docs/marketing/growth-lead.md. Week 1 plan: docs/marketing/week-2026-12-08.md. Day 1 done: 5 widget drafts, tracker, 8 opportunities, focus.md. **Review 12/10: 125 people** (crew members +12, iPhone +18 in 2 days); 15 widget pitches out or drafted, 0 replies yet; Instagram storm card not posted 2 days (0 visits); 5 scouted, 4 proposed (13 white Christmas TV pitch, 14 Android in the welcome note, 15 DailyStoke: no to the EUR500 paid feature, 16 MLK club crews), Play promotional content dropped (new apps not eligible) | C runs it, J approves | Live 12/8 |
| 0a | **Android 2.0 and Plus on Android are live (12/9).** 3 Play products active, 15% fee enrolled, /app and /plus updated. Data safety and location declaration in review (submission 5). J: verify the bank deposit. C later: Play's edge-to-edge warnings for the next build, follow-ups (name with POST /plan, iOS jump guard, Health Connect, My Resort widget) | J then C | Live |
| 1 | Founding membership in Stripe: Payment Link, webhook, 3 Railway variables. Confirm the terms ($19, Pro free for 2027-28 and 2028-29) | J | Built and live, hidden until set up |
| 2 | Resend Pro upgrade ($20/mo). The free cap blocks list growth | J | Waiting |
| 3 | Send the welcome note to subscribers (/admin/subscribers) | J | Waiting, after #2 |
| 3a | Pass widget outreach: 35 checked targets near the new pass pages, 3 templates. Start with Leavenworth Chamber, Friends of Berthoud Pass, Visit Truckee Tahoe, Silverton Avalanche School, Shrine Mountain Inn (`docs/outreach/2026-12-pass-widget-outreach.md`) | J | Ready to send |
| 3b | 46 pass/town weather pages (41 with live DOT webcams) + /mountain-pass-weather hub + 5 highway pages (/i-80-, /highway-50-, /i-70-, /i-90-, /i-25-road-conditions), all live 12/7. Check indexing and first rankings ~12/14 (loop.json + Bing). Recheck SNOTEL stations picked while USDA was down. Next ideas: cheapest ski resorts (1.6k), Colorado Springs (720), resort webcam page rankings | C | Live 12/7 |
| 3c | Weekly loop 12/7: Epic Pass and Epic Day Pass pages now say off sale (epicpass.com, 12/7) and keep the final price; Ikon prices re-verified; full official Epic resort list + direct answer on /epic-pass-resorts (AI gap); opening-dates answer gives counts and next openings (AI gap); email box moved up on /when-do-ski-pass-prices-go-up; title tests on /getting-there/los-angeles-to-mammoth and /ikon-pass-resorts. Judge 12/14 (citations) and ~1/4 (search) | C | Live 12/7 |
| 4 | Forecaster pitches round 1: 3 emails sent 12/4 (Josh Fox, Errol Kerr, Mammoth Snowman). Still to paste: Gorge Is My Gym DM and Seth's Weather form (`docs/outreach/2026-12-forecaster-pitches.md`) | J | Emails sent 12/4. Follow up Dec 11 if no reply |
| 5 | Post the storm call card on the next storm day and the weekend card Thursday (/admin, Share cards: image, caption, tagged link) | J | Cards live 12/4 |
| 6 | Forecaster's take box: paste a partner's take at /admin/forecasters when one says yes | J | Built 12/4 |
| 7 | OpenSnow "cost" and "worth it" answers on /snowway-vs-opensnow | C | Done 12/4 |
| 8 | Season scoreboard in the Monday email (shares, crews, forecaster clicks, founding members) | C | Done 12/4 |
| 9 | Delete `APNS_ENV` on Railway (pushes retry the test server first) | J | Waiting |
| 10 | Google Play: wait for review. Claude then checks the pre-launch report | J then C | Submitted 12/4 |
| 11 | Put the 2.0 server changes live | C | Done: everything is on main and live (latest 12/7) |
| 12 | **Ship iPhone 2.0 (Justin, 12/8):** test on the phone, run docs/app-store-submit-checklist.md, update App Privacy (crews get ski day totals; "rode with" sends a friend's first name, never phone numbers), archive and submit. Everything new after this goes in 2.1 | J | Approved 12/8 with all 3 Plus products; releases automatically (store showed 1.0.3 until it rolls out, up to 24h) |
| 13 | Website matches the app (branch `web-match`, on top of `native-ios`). Crew, trip and Plan pages done (sky, glass cards, the week as bars, white buttons, who's in on top). Resort pages and homepage built but need Justin's OK (protected winners). After each ships: a week of PostHog (signups, affiliate clicks, crew and trip answers) and Search Console; A/B test the homepage and resort pages | C, J approves | Built 12/5, before/after screenshots sent |
| 14 | Native home airport setting, and the resort screen's hour by hour, snow report and flights | C | Done 12/5 (1467e97 on `native-ios`): no web pages left in the app's main screens. Also fixed the review leftovers |

## App: done 12/7, next for 2.1

Done 12/7 (all on main, in the 2.0 build): Plan starts on next weekend from Sunday and labels the days its number
covers; every tab's title row matches Powder's height, with the profile on every tab; "rode with" for friends not on
SnowWay (Contacts or a typed name, a text with a snowway.app/r/ link, invited chips, the friend's app joins a small crew
and adds the day; security review fixes done); install handoff by Apple's Paste button for crew, trip and ride tag
links (no tracking SDK); email asks on your own day screen ("Where to ride next") and on the tag page for friends not on
an iPhone; app signups record which card they came from. Signups were 10 in the last 30 days for 2,488 visitors (PostHog
project 342148), so about 0.4%.

| # | What | Owner | Status |
|---|---|---|---|
| A1 | Permission screens with a picture of the payoff: example ski day on the location and Track permission screens (the alerts step already had a sample alert) | C | Done 12/7, in 2.0 |
| A2 | "Start ski day" in Control Center, the Action button, Siri and Shortcuts; resort name and distance on the Lock Screen tracker; "My Season" widget (Home and Lock Screen) | C | Done 12/7, in 2.0 |
| A3 | Logbook: one bar per day colored by resort; lift rides in the lifetime card | C | Done 12/7, in 2.0 |
| A4 | Plus lineup for trip skiers (J 12/7: most people ski one trip a year): Trip Pass (7 days of Plus, non-renewing, $4.99, "see the year" card on the second), yearly $14.99 at a "founding price" with a 7-day trial, founding lifetime $39.99, no monthly, no Day Pass. Free keeps your last 7 ski days for good (was 7 calendar days). Season logbook added to the Plus list. Raise yearly later and keep early subscribers at their price. Justin creates the products in App Store Connect | C built 12/7, J creates products | In 2.0 |
| A5 | Email ask on the Plus welcome screen (Thursday Powder Report, placement plus_welcome) | C | Done 12/7, in 2.0 |
| A5b | **Parked 12/8 (growth first): US web checkout with Stripe for Plus** (J 12/7: "i want to see how that would work"). US App Store only, next to Apple's purchase (keep both, compare conversion). Flow: Plus screen checks the storefront country, "Subscribe on snowway.app" opens Safari with a one-time code for this install, Stripe Checkout (card or Apple Pay, 7-day trial), webhook marks the install as Plus until a date, return page opens the app. Stripe bills the renewals; the app asks our server at launch. "Manage billing" opens Stripe's customer portal. New phone: email magic link. Trip Pass and lifetime as one-time Stripe payments. Saves about $1.35 per yearly subscriber vs Apple's 15%. Before building: re-check Apple's current US link-out rules (3.1.1(a), Epic ruling) and whether IAP must still be offered. Show Justin a working demo first | C | Next |
| A5c | **Crew trips: built 12/7, ships in 2.0 build 10.** Start a crew asks where and (optional) when, which makes the trip. The crew screen (app and web) leads with the trip: countdown, snow on your dates, who's in, places to stay for the crew. The trip screen gets a recap leaderboard (days, vertical, runs, top speed) with "Send to the group chat". Invite text names the trip. Weekly pick and pass ranking moved under "Chasing snow this week?". Next: a recap share picture (OG image) | Done | Shipped |
| A5d | Snow map button on Near me too (J 12/7 looked for it there; today it is only on the Powder tab, next to the pass picker) | C | 2.1 |
| A5e | Resort page: turn "Send to crew" into "Plan a trip here" (opens Plan with that resort; pick dates, Start this trip; pick a crew or make one). Keep the share icon for sending the forecast (J 12/8) | C | Built 12/8, in 2.1 |
| A5f | New crew with no days yet: hide the empty "This season" box until someone records a day | C | Built 12/8, in 2.1 |
| A5g | **Crew referral reward (J 12/8):** "Get 3 friends into your crew, get a month of Plus free." Give the month with Apple offer codes (one-time codes Apple issues; no outside unlock). Checked 12/8: allowed with one-time offer codes on the yearly plan, Free 1 month, set to not auto-renew (Apple names member referral as an offer code use). Never unlock Plus ourselves. J creates the offer and 500 codes; C builds the code pool and the in-app redeem | J then C | Next, 2.1 |
| A5h | Trip recap share picture: after a crew trip, one picture for the group chat (where, the snow, who came, everyone's days) with the crew link. Every share is a new visitor | C | Built 12/8 (fc4976f), in 2.1 |
| A5i | Snow pages' alert box sends the free Powder Calendar PDF too, plus an app link on iPhone (e8b43ca, 12/8). Check signups per page in PostHog on 12/15 against 0 of 94 on /where-is-it-snowing before | C | Live 12/8, measure 12/15 |
| A5j | Winter town pages (Park City, Breckenridge, Lake Tahoe and the rest; ChatGPT landing pages) now show the Powder Calendar box right after the short answer (676a5fc, 12/9, focus.md item 1). Check their signups in PostHog on 12/16 against 0 before | C | Live 12/9, measure 12/16 |
| A5k | Christmas pages (/best-ski-resorts-for-christmas, every /christmas-in-* town page, /guides/holiday-ski-trips) and /guides/colorado-ski-resorts-for-families now show the Powder Calendar box right after the short answer (12/10, focus.md items 1 and 5). Lower boxes moved or dropped so no two sit within 3 phone screens. /where-is-it-snowing skipped: its PDF alert box is already 1.6 screens below the answer. /resorts/lake-louise and /resorts/cataloochee not done (shared resort template, guarded pages on it). Measure signups on 12/17 against 0 before | C | Live 12/10, measure 12/17 |
| A5j | 2.1: ask for an App Store rating when you close a real ski day (3+ runs); the native screens never asked (95925a6). Ratings move downloads | C | Built 12/8, in 2.1 |
| A5k | 2.1: milestone badges you can share: first day of the season, 10, 25, 50 days, 100,000 ft of vertical, fastest run. A picture for the group chat with the app link | C | Built 12/8, in 2.1 |
| A5l | 2.1 listing: the tracker isn't in the subtitle or keywords. Proposed subtitle "Powder Alerts & Ski Tracker" (27) and add tracker and vertical to the keywords. Keywords and subtitle only change with a new version | C drafts, J OKs | With 2.1 |
| A5m | App Store pages after 2.0 rolls out: refresh the Ikon, Epic and Crew product pages with 2.0 screenshots; add a Ski Tracker page (needs "tracker" in the 2.1 keywords) and an Indy page; Presidents' Day In-App Event and nomination; new promo text | C builds art and steps, J clicks | This week |
| A5n | 2.1 welcome fix (tester 12/8: the first screen felt stuck): button says Continue, the "drag across the week" hint is gone, Skip on the first two screens, and swiping works like the bars suggest (not yet tried on a phone: check in TestFlight). Watch welcome_skip, welcome_swipe and welcome_step in PostHog after 2.1 | C | Built 12/8, in 2.1 |
| A5o | 2.1 screenshots: a hero first slide for iPhone and iPad (headline, the snow number, a ski day picture), because Messages builds the App Store link card from the first screenshot. iPad's split-screen shot stops being first | C | Next, 2.1 |
| A6 | Reported conditions like OnTheSnow (24-hour snow, base, lifts open) | C researches a permitted source first | Later |
| A7 | Strava-style challenges (100K vertical, 5 mountains, crew vs crew) | C | Later, once enough people track (J 12/7: don't overload) |

## Next (before the January search peak)
- **C: Affiliate rows, weekly from 12/17 (growth-loop step 4c, loop.json `affiliate_placements`); first real read ~12/24.** Shipped 12/10: Amazon gear rows (placements resort_top_gear, guide_gear, compare_gear, powder_report_gear, snowing_gear, region_gear, month_gear, route_gear, snowmobile_gear, home_gear) and hotel buttons under comparison answers (compare_book). Baseline before: about 78 Amazon clicks a month, mostly from product guides; resort gear box 6. In PostHog, count affiliate_click by placement per 1,000 views; keep what earns, cut rows that get nothing. Next idea if resort rows work: weather-matched items in the top row.
- **C: Forecast accuracy report (~1/15).** Capture is live since 12/10: a daily 7:20am job freezes each day's forecast (`forecast_snapshots`) and records station snow (`snow_observations`, 86 SNOTEL and NOAA stations). Once there are about 5 weeks of data, score day 1, 3 and 7 forecasts (hit rate on 1"+ days, average miss in inches), tune the snow math, then publish a methods and accuracy page as a pitch for meteorologists and reporters.
- **Remaining local ski areas (from Wikipedia's US list, 12/6):** 130 added 12/6. Still missing, each needs coordinates, lift elevations or a 2026-27 source before it can go in:
  - No coordinates found (57): Eaton Mountain, Lonesome Pine Trails, Blue Hills Ski Area, Easton Ski Area, Otis Ridge, Ski Ward, Kanc Rec Area, Mount Eustis, Red Hill Ski Club, The Balsams Wilderness, Beartown Ski Area, Big Tupper Ski Area, Hickory Ski Center, Oak Mountain, Royal Mountain, Snow Ridge Ski Resort, Swain, Thunder Ridge Ski Area, Toggenburg Mountain, Ski Denton, Mount Aggie Ski Slope, Ski Four Lakes, Ski Snowstar, Mt. Crescent Ski Area, Challenge Mountain, Hickory Hills Ski Area, Mulligan's Hollow Ski Bowl, Otsego Club & Resort, Petoskey Winter Sports Park, Swiss Valley Ski and Snowboard Area, Treetops Resort, Book Across the Bay, Camp 10, Kettlebowl, Keyes Peak, Navarino Slopes, Powers Bluff, Standing Rocks, Telemark Lodge, Triangle Sports Area, Elk Ridge Ski Area, Mount Lemmon Ski Valley, Sunrise Park Resort, Howelsen Hill Ski Area, Pajarito Mountain, Shell, Majestic Heli Ski, Ski Land, Alta Sierra, Buckhorn Ski Club, Donner Ski Ranch, Mount Shasta Ski Park, Mount Waterman, Las Vegas Ski and Snowboard Resort (Lee Canyon), Mount Rose, Hurricane Ridge, Meany Lodge
  - No lifts mapped in OpenStreetMap (22): Pleasant Mountain, Strafford, Brattleboro, Woods Valley Ski Resort, Schwenksville, The Homestead, Raging Buffalo Snowboard Park, Sleepy Hollow Sports Park, Blackhawk Ski Club, Nordic Mountain, Sandpoint, Blacktail Mountain, Nordic Valley, Ten Sleep, Cokeville, Cody, Arctic Valley, Moose Mountain, Echo Valley, Summit Central, Summit East, Summit West
  - Unverified for 2026-27 or no official site (27): Mount Jefferson Ski Area, Pinnacle Ski Club, Abenaki Ski Area, Arrowhead, Franklin Veterans Memorial Recreation Area, Storrs Hill, Bellows Falls, St. Albans, Lyndon, Middlebury College Snow Bowl, Plymouth Notch, Brantling Ski Slopes, Boyce Park, Ski Big Bear, Cloudmont Ski & Golf Resort, Oglebay Resort, Mt. McSauba Recreation Area, Mount Itasca, Chapman Hill Ski Area, Cranor Ski Area, Hesperus Ski Area, Lake City Ski Hill, Cottonwood Butte, Bear Paw Ski Bowl, Elko Snobowl Ski and Bike Park, Warner Canyon, Sitzmark Ski Area
- **43 hills ready to add (12/6 research, scratchpad r5/hills.yml):** 2026-27 season and coordinates confirmed; waiting only on lift elevations because the OpenStreetMap Overpass servers were down all day. Retry, then run the usual build.
- **Recheck opening status** (43 more confirmed 12/6; about 150 small hills still have no date, mostly waiting on cold weather) for the resorts still unverified (Mid-Atlantic, Midwest) once they post dates; DCSki and resort snow reports are the best sources.
- **Mexico page follow-ups:** confirm end dates for the "operating now" routes in January; add MEX-DEN airline press releases if they appear.

| # | What | Owner | Status |
|---|---|---|---|
| 11 | Regional forecast pages: 7-day forecast answer and forecast wording on the state and Tahoe pages (done 12/4). Next: check rankings in 2 weeks | C | Done 12/4, recheck Dec 18 |
| 12 | **Design push (top priority, J 12/4):** native iPhone app 2.0 on local branch `native-ios` (not pushed). Done: native tab bar, Powder, Near me, resort forecast with chart, native welcome, one-tap alerts, native Crew tab, motion. Round 3 (12/4, design-award pass): touch-and-drag snow chart, skies that match the forecast, Liquid Glass, cyan only for snow, simpler resort header, storm countdown on the Lock Screen. Round 4 (12/5): zoom into a resort, snow that piles up on storm cards, a first launch you drag, audio graph and big-text layouts, snow map, widgets and Watch restyled, iPad support, native Plan and Alerts tabs. Live fix 12/5 (002e6f9): from 12/4 8:53 AM to 12/5 about 1:25 PM a script error stopped Stay22 affiliate links and web analytics on every page; fixed, with tests that run the script. 12/5 afternoon: native Near me never empty, offline-safe screens, email signup in the app, PostHog on native screens, storm-dated lodging card, app skin for web pages, one-step back, native Start a crew. Plus plan drafted (docs/plans on the branch), to be built as its own feature. App icon: still open, glass-native options next. Next: Justin picks the icon and reviews in the Simulator, test on a real iPhone, iPad screenshots, then TestFlight. Notes: `docs/design/native-ios.md` on the branch | J reviews, then C | Ready for review |
| 13 | Apple featuring nomination for Presidents' Day (Feb 15), due by Jan 15. Needs 2.0 live first | J | Final draft 12/6: docs/design/featuring-nomination-presidents-day.md. Submit check: docs/app-store-2.0-submit-check.md (open: Alerts tab button wording) |
| 14 | Forecaster round 2: Chris Tomer, SnowAlarm, Matt's Weather Rapport, Jim Woodmencey, Hudson Valley Weather, Eastside Weather | J sends | Drafted 12/6: docs/outreach/2026-12-forecaster-round2.md. Send after round 1 replies (Dec 11) |
| 15 | Pass partner pitches: Mountain Collective, Power Pass, Snow Pass, Powder Alliance. Indy waits for 2027-28 | J sends | Drafted 12/6: docs/outreach/2026-12-pass-partner-pitches.md |
| 16 | "I called it" card: forecast vs reported, only from real recorded numbers | C | Idea |
| 17 | Pass cards (Ikon, Epic, Indy, Mountain Collective): best 3 this week, in /admin Share cards | J posts | Live 12/6. Post one early each week |
| 18 | Short storm-call videos (TikTok, Reels, Shorts) on storm days | J (C gives the numbers) | Not started |
| 19 | MLK and Presidents' Day data studies: /mlk-weekend-skiing and /presidents-day-weekend-skiing live 12/6. Next: press pitches to ski-town papers (late Dec for MLK) | C drafts, J sends | Pages live |
| 20 | Search Console indexing: automatic every day from 12/6 (bin/index-daily, 10am and 3pm on Justin's Mac, until the daily quota). Needs the Mac awake and Chrome open | C (automatic) | Running |
| 21c | ChatGPT business agent: live 12/5, but the preview kept failing ("could not respond"), so its answers are untested. Test it in ChatGPT: links to snowway.app pages, no made-up snow numbers, one offer per answer. Then watch Agent insights in the Business Hub | J tests, C reviews answers | Test by Dec 8 |
| 21b | ChatGPT Business Hub: add a one-item product feed for the Founding membership once Stripe is set up (#1). No affiliate products in the feed. Check the Products tab for anything that isn't ours | J | After #1 |
| 21 | Next iOS build: add the Founding Member line to the App Review notes (already in docs/app-store-listing.md) | J | With the next build |

## Ongoing
- Copilot check by hand once a month in Bing Webmaster (AI Performance, Pages tab). Next: early January.

- Thursday: powder report post, weekend card, Reddit draft, 2 or 3 local press pitches (J).
- Storm days: storm call card and a short video (J).
- Monday: growth email scoreboard. Review what each card and partner brings in (C reports, J decides).
- Monthly: AI citation check (C), Search Console review (J).

## Open decisions for Justin

- Founding member terms ($19, two free Pro seasons).
- Session replay in PostHog: on or off.
- 7 weak SNOTEL station matches (Claude recommends leaving them as model estimates).

## Later (after the season or when traffic grows)

- **Free year of Plus for early crews (Justin's idea, 12/5).** Offer the 1 or 2 crews already using the app (people
  Justin doesn't know) SnowWay Plus free for a year in exchange for feedback. Reach them through a crew member who gave
  an email, or a note on their crew page if nobody did. Use Apple offer codes when Plus ships (2.1). They become the
  first testers and, if they like it, the first reviews.
- **Skier profiles and a gear closet (Justin's idea, 12/5).** Each crew member gets a profile: their own photo (in
  place of the initial circle on crew pages), home mountain and pass. Later a gear closet: their skis, boards and boots,
  to track and show off to friends and the crew. Natural home for Amazon gear links and for SnowWay Plus tracking
  stats next season. Needs a light identity (the crew member token works today, no accounts) and photo moderation.
- SnowWay Pro (paid tier). Founding members get it free.
- College ski clubs, ski clubs and shops: free crews, widget and counter cards.
- New England study and backlink round 5.
- From the Slopes/OnTheSnow review (docs/plans/competitor-notes.md), 12/6: day screen, season logbook, Rode with + crew leaderboard, Near me pin, Track tab: BUILT. Next: Plus Day Pass (one day of Plus, then "the year is only $X" prompt; Justin creates the product), Family Sharing switch on Plus (Justin, App Store Connect), testimonials from Justin's friends, reported conditions like OnTheSnow (find a data source we may use first), Backcountry as a third activity later. App Privacy answers: crews now get ski day totals (resort, date, vertical, runs); check the label before 2.1 submit.
- GPS tracking like Slopes: BUILT 12/6 (2.1). Live map, distance moved and elevation, resort lifts and trails for 363 resorts (OpenStreetMap via OpenSkiMap, script/resort_maps.py; rebuild a few times a season), runs named by trail. Next: rename old days from their raw logs, Watch app, snow match. Partnerships with other tracking apps: later.

- **Affiliate revenue on admin (later, Justin asked 12/5):** clicks are already tracked by merchant and page. Build revenue when the first commission shows in any network dashboard: start with a monthly manual entry per program (Stay22, Impact/REI, AvantLink, Amazon), then pull reports by API for the biggest earner. Goal: revenue per click by page, to steer content.

- **Design award look (Justin, 12/6): do every item in docs/plans/design-award-plan.md, one at a time, verified before the next.** First: polish pass and clutter.

## Done (recent)
- 12/6 app polish (build 6): Plan recommends only open, in-season resorts, closest first on snow ties (no more Argentina in December); planner is one slim When/Where/Who bar; resort page has one rooms button when a storm card shows, whole Webcams/Trail map words, Gear as a full row; Near me lets you pick your location, a ski town or a resort (Plan uses it too); forecast refresh retries failed resorts; "every 6 hours" promise dropped. Check after deploy: how many resorts fail each refresh (logs).
- 12/8 daily content: "Denver to Aspen without a car" section on /getting-there/denver-to-aspen: leg-by-leg table (A Line $10, Bustang $28, VelociRFTA $5, $43 total), which Bustang buses meet an Aspen bus at West Glenwood this winter, and 2 FAQ answers. Route pages now take optional `transit` and `faqs` in db/routes.yml, so other car-free routes (SLC to Park City, Reno to Tahoe) can get the same table. Judge ~1/5 on "transportation from denver to aspen" (position 34 to 56 on 12/7).
- 12/6 daily content: "Snowiest ski resorts in Colorado" section on /snowiest-ski-resorts (reported vs USDA measured snow, Wolf Creek alert box), for the AI citation gap. Same table for Utah next if Colorado gets cited.
- 12/6: 130 more local ski areas nationwide (365 resorts), Buffalo/Chicago/Detroit/Milwaukee/St. Louis city pages, Spanish /esquiar-desde-mexico, 14 more opening statuses, single-point forecasts for small hills (Open-Meteo budget).
- 12/5 night: App Store 2.0 screenshots for every size (6.9", 6.3", Duo outer and inner, iPad 13") with pop-out cards;
  share images redone (data-first link preview and alert picture, cyan poster for Save image and crew cards); Plan
  When/Where/Who card, resorts-by-state picker, "You" on trips, clear powder alert on-state, crew faces for big crews;
  version 2.0 (build 5) archived and ready to upload. Waiting on Justin: the two pushes, the upload, APNS_ENV.
- 12/5 City targeting (03e4fb6): "Flying to ski from" tables on the Texas, Atlanta and Florida pages (57 sourced nonstops, db/ski_flights.yml); 7 new metro pages (Colorado Springs 3,600 Dec searches, SF, San Diego, Nashville, Columbus, Cincinnati, Indianapolis); 6 duplicate /ski-resorts-near-<city> pages 301 to the older hubs. NEXT: (1) add missing local hills so Detroit (Mt. Brighton, Pine Knob, Alpine Valley), Minneapolis (Buck Hill, Hyland, Welch, Wild Mountain), Pittsburgh (Hidden Valley, Laurel), Milwaukee, Buffalo, Cleveland, St. Louis pages are accurate; (2) hubs rank 8 to 20 for their city: add tables, answers; (3) Mexico: only MEX-SLC and GDL-SLC/RNO confirmed, MEX-DEN unconfirmed (united.com blocked).
- 12/5 Christmas in Leavenworth (b01dbfa): awareness page, 60,500 December searches. Not a ski town; `nearby: true` in db/christmas_towns.yml switches wording to skiing nearby (Stevens Pass, Mission Ridge). First in the indexing queue. No Christkindlmarkt in 2026 and no tree-lighting ceremony; Leavenworth NYE had no 2026 source yet, recheck mid-December.
- 12/5 Christmas push (28445c2): /best-ski-resorts-for-christmas got a 20-resort Christmas Day snow scorecard, towns compared, "open on Christmas Day" (9 sourced facts), picks, mid-page signup (1,072 to 2,410 words). Town pages got at-a-glance tables, dated event tables with Event markup, Christmas Day lift facts, getting there. 6 new towns: Stowe, Jackson Hole, Telluride, Big Bear, Banff, Winter Park (about 11,500 December searches). Open-now: 32 statuses re-verified 12/5, by-state table. Still unverified opening status: sun-peaks, mont-tremblant, stevens-pass, stratton, granite-peak, silverstar (recheck next week). Next: check town page rank and indexing around 12/15; Aspen 12 Days of Aspen had no 2026 source yet.
- 12/5: Search Console indexing queue now goes highest value first (bin/index-priority, docs/growth/index-priority.tsv): score = this or next month's searches; Christmas-trip pages and gift guides pinned first through Dec 26 / Dec 20. Add a first_until date for any future seasonal push (Presidents' Day, spring break).
- 12/5 late: robots.txt stops search crawlers on query-string URLs (Bing "limited crawl capacity"; the crawl-rate setting was already at max). 20 round-5 link emails sent by Justin. New pages: /snow-forecast-map ("snow forecast map" 22,200 searches in January) and /when-does-it-snow-in-new-england (NOAA GHCN-Daily, 16 stations, 20 ski areas). Tracking: weekly backlink snapshot (quality linking sites, baseline 5 of 74 on 12/5) and a per-push scoreboard (db/growth_initiatives.yml) in loop.json and the Monday email. 4 follow-up drafts for Dec 9-10; directory kit ready.
- 12/5 night: Copilot read in Bing Webmaster: 390 citations through 12/2 (167 on 11/29), 75 to 79 a day, 31 pages. Most-cited are guides, drive routes, best-time pages and pass-price dates (docs/geo-checks/2026-12-05-copilot.md). Shipped 8 new drive routes (045ea8f): Montreal-Tremblant, LA-Big Bear, Reno-Mammoth, Calgary-Lake Louise, Denver-Beaver Creek, NY-Stowe, Las Vegas-Brian Head, Boise-Sun Valley. 11 more ranked in docs/growth/route-backlog.md; the Monday loop adds one a week.
- 12/5 evening: Monday email and loop.json show signups by page every week (form page, first landing page, platform, busiest pages with none); the loop now makes up to 3 conversion fixes a week. New AI checks: Google AI Mode (live) and Grok (waits for XAI_API_KEY). Meta AI and DeepSeek have no web-search API, so only their visits are counted. Daily automatic indexing.
- 12/5: Growth loop fixes (b0d8ab2). The ChatGPT citation check now runs through DataForSEO (the OpenAI spend cap failed every 11/29 check). AI-citation changes are measured by the citation check, and the five 11/29 fixes logged as "skipped" are live (scored from 12/30). The signup benchmark counts every page (it read 0 before). PostHog note marks the 12/4 to 12/5 tracking outage.

- 12/4: Crew invites join on open. Friends who opened an invite and tapped Download app were landing in the app with no crew. Now opening the link joins them (name and pass are one optional step), "Get it" carries their spot into the app, and /admin/crews shows opened, app taps and joined for each crew. The 2.0 app also offers Paste on first launch (local branch).

- 12/4: Search Console content gaps, batch 1: snowmobiling (cost and where to go), ski-in/ski-out (slopeside areas at 44 resorts), all-inclusive (vacations wording), cited reviewer picks for snowboard bindings, ski pants and snow boots, famous apres bars, snowboard wax no-iron FAQ.
- 12/4: Storm call and weekend region share cards with captions and tagged links; crew page leads with "Share to group chat".
- 12/4: Forecaster pitch drafts, round 1 (5 forecasters).
- 12/4: Founding membership (Stripe link-out, webhook, thanks page), dated stay page for storm trips, alert opt-in sample notification, Open Settings button for blocked alerts.
- 12/4: Season growth plan and forecaster list.
