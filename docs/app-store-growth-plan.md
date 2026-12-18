# SnowWay App Store and Google Play growth plan (2026-27 season)

Written 2026-12-01. App Store id 6840412790. iOS 1.0 has been live since 2026-11-30, and 1.0.2 (build 3) is waiting for review.
Google Play waits on D&B (see `docs/JUSTIN_TODO.md`). Every limit and rule below links to its source. Lines marked
**Judgment** are my call, not a documented rule.

Most SnowWay traffic is web SEO, so the biggest app lever is turning snowway.app visitors into tracked installs. The
second lever is App Store surfaces that are cheap to use this season: In-App Events, custom product pages, the new
search results asset, and featuring nominations.

Two things to fix in the listing itself:
- **Name check.** `docs/app-store-listing.md` says "SnowWay: Ski Snow Forecasts" (plural). Use one spelling everywhere.
- **The keyword field wastes about a third of its space.** It repeats "powder", "alerts", "resort" and "report" from
  the subtitle, and "weather", which is the category. Apple says not to repeat words from the name, subtitle or
  category, and counts plurals as duplicates ([App Store search](https://developer.apple.com/app-store/search/)).
  See section 9 for the fix.

---

## Status (updated 2026-12-01)

Done 2026-12-01:
- Campaign tokens on every snowway.app App Store link (pt=128066961): web-header, web-apppage, web-crew, web-banner,
  ai-llms, em-<email> through /app. Report: App Store Connect > Analytics > Campaigns (needs 5+ downloads per token).
- Universal links cover the whole site (AASA "/*" minus admin, API, images, feeds, email links).
- Promotional text: holiday version (rotate Jan 4 to the MLK line).
- Submitted for review (one submission, 6 items): In-App Event "Christmas Week Powder Watch" (Dec 19 to Jan 3,
  publishes Dec 5, High priority, Special Event); Asset Library header (snowway-header-winter.png) and search results
  (snowway-search-winter.png), both without "Free"; custom product pages Ikon Pass, Epic Pass, Ski Crews.
- Featuring nominations submitted: App Launch ("SnowWay launch", Dec 1) and New Content ("Christmas Week Powder
  Watch", Dec 19), both with the event attached.

Correction to section 2: "ikon" and "epic" are NOT in the current keyword field (it has resort, conditions, weather,
snowboard, totals, storm, mountain, widget, crew, trip, near, snowfall, skiing, lift). So only Ski Crews got keywords
(crew, trip). Ikon and Epic pages get their keywords after 1.0.3 ships the new keyword string (section 9).

Next:
0. 2026-12-01: all 6 items approved (submission 3a401a18). snowway.app now links pass pages to the Epic/Ikon CPPs and crew/plan/trip pages to Ski Crews (AppLinks::PRODUCT_PAGES, ppid on every link, campaign tokens kept). Event publishes on its own Dec 5. Still to do: attach header/search assets in App Store Connect.
1. When the 6 items are approved: attach the header and search assets to the main product page (and the 3 CPPs);
   copy each CPP URL and point the matching snowway.app "Get the app" links at it (pass pages, crew pages), keeping
   the ct token.
2. 1.0.3 (build 4) prepared 2026-12-03: version bumped in Xcode, keyword string in `docs/app-store-listing.md`
   (99 characters, adds epic, ikon, indy, pass, colorado, utah, tahoe). Justin: run the submit checklist, archive and
   upload, create version 1.0.3 in App Store Connect, paste the keywords, Add for Review. After approval: assign
   ikon / epic to the two CPPs. Review prompt now also asks ~10 seconds after a powder alert tap (web change, live
   without the build).
3. DONE 2026-12-02: MLK Weekend Powder Watch event APPROVED 2026-12-02 (submission 3b2897b2; publishes Dec 25, runs Jan 8 9am to Jan 18 9pm CST, High, Special Event, deep link https://snowway.app/plan?when=mlk, art docs/store-assets/app/events/mlk-*.png) and New Content nomination submitted (publish Jan 8, event attached). Next: Presidents' Day event + nomination by Jan 15 (calendar row 4).
3b. SUBMITTED 2026-12-11 (one submission, events only, not tied to 2.1): "Ikon vs Epic January Snow" (runs Jan 1 9am to Jan 31 9pm CST, publishes Dec 18, Normal, Special Event, deep link https://snowway.app/ikon-vs-epic, art ikon-epic-event-*.png) and "Presidents' Day Powder Watch" (Feb 5 9am to Feb 15 9pm CST, publishes Jan 22, High, Special Event, deep link https://snowway.app/plan?when=presidents, art presidents-event-*.png). Both APPROVED 12/11 (submission eca66e86). New Content nominations submitted 12/11 with each event attached: Ikon vs Epic (publish Jan 1) and Presidents' Day (publish Feb 5).
3c. 2026-12-17: Spring Break Powder Watch art made (docs/store-assets/app/events/spring-event-card.png 3840x2160 and spring-event-detail.png 2160x3840, same flat illustrated style as the others, no text or logos). Copy in calendar row 5. Submitted 12/17 10:28pm CT (event id 6848941203, Waiting for Review): Special Event, High, publish Feb 15 9am CST, runs Mar 1 9am CST to Mar 31 9pm CDT, deep link https://snowway.app/, purpose left at "Appropriate for all users" (calendar row 5 said lapsed users). New Content nomination submitted too (publish Mar 1, event attached). Promo text MLK swap on Jan 4 is on Justin's calendar. PNW storm 12/17 skipped for a Storm Watch event: it hit the same day, so it missed the 4-days-ahead rule.
4. Weekly: check Campaigns, Product Pages and In-App Events analytics in the growth loop.

---

## (a) Do this week, ranked by impact per hour

| # | Action | Time | Why it ranks here |
|---|---|---|---|
| 1 | **Submit two featuring nominations today.** (1) "App Launch" for SnowWay. (2) "New Content" for Christmas Week Powder Watch, with the event attached once it exists. | 30 min | Nominations cost nothing. Apple asks for at least 3 weeks of lead time ([nominate help](https://developer.apple.com/help/app-store-connect/manage-featuring-nominations/nominate-your-app-for-featuring/)), so Christmas is already tight. App Launch is the one nomination that only fits right now. |
| 2 | **Tag every App Store link on snowway.app with a campaign token**, including the Smart App Banner. Create one campaign link in App Store Connect to get the provider token (`pt`). Scheme in section (d). | 1 to 2 h (code change plus UX gate) | Web is where most visitors are. Without `ct`, iPhone Chrome visits count as "App referrer: Chrome", not snowway.app ([Acquisition sources](https://developer.apple.com/help/app-store-connect-analytics/acquisition/acquisition)), so you can't tell which pages drive installs. |
| 3 | **Build and submit In-App Event 1: Christmas Week Powder Watch.** Card and detail images plus copy (section b). Submit the day 1.0.2 is approved, because the deep link needs universal links. | 2 h | An event can be promoted up to 14 days before it starts ([In-App Events](https://developer.apple.com/app-store/in-app-events/)). Publishing by Dec 5 gets the full 14 days before Dec 19. |
| 4 | **Make the search results asset (3:2) and the product page header (21:9)** in Asset Library. Submit them on their own, without a new build. | 2 to 3 h | New since 2026-10-05 for iOS 27 and iPadOS 27 ([Apple news](https://developer.apple.com/news/?id=ljpl7kyn)). Most competitors won't have one yet. |
| 5 | **Create 3 custom product pages (Ikon, Epic, Crew)** with assigned keywords and deep links (section 2). | 2 to 3 h | A page with assigned keywords shows in search for those words instead of the default page ([configure CPPs](https://developer.apple.com/help/app-store-connect/create-custom-product-pages/configure-multiple-product-page-versions)). "ikon", "epic", "crew" and "trip" are already in the approved keyword field. |
| 6 | **Change the promotional text to the holiday message.** | 10 min | You can change it any time without a new version ([product page](https://developer.apple.com/app-store/product-page/)). It doesn't affect search, so write it for people, not keywords. |
| 7 | **Write the new keyword string now. Ship it with the next version (1.0.3).** | 15 min | Keywords only change with a new version. Have it ready so it isn't forgotten. |
| 8 | **Reply to every review and turn on review email alerts.** | 15 min/week | The reviewer gets notified and can update their review ([ratings and reviews](https://developer.apple.com/app-store/ratings-and-reviews/)). At low volume, one fixed 3-star review moves the average. |
| 9 | **Add App Store Connect numbers to the weekly growth loop** (section 7, "Weekly check"). | 20 min/week | Campaign data shows only after 24 hours and 5 first-time downloads ([campaign links](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/)). Start counting now. |

Since Oct 2025, In-App Events, custom product pages and similar items can be submitted while another submission is
pending ([iClarified, 2025-10-29](https://www.iclarified.com/98906/apple-expands-app-store-marketing-tools-with-more-custom-pages-offer-codes)), and
they don't need a new app version ([App Review](https://developer.apple.com/distribute/app-review/)). App Review handles
about 50% of submissions within 24 hours and 90% within 48 hours ([App Review](https://developer.apple.com/distribute/app-review/)).

---

## 1. In-App Events

**Rules and limits** (from [In-App Events](https://developer.apple.com/app-store/in-app-events/) unless noted)
- Up to 10 events published on the App Store at once, and up to 15 approved in App Store Connect at once.
- Each event can last up to 31 days. You can promote it up to 14 days before it starts.
- Name: 30 characters, Title Case. Short description: 50 characters, sentence case. Long description: 120 characters.
- Badges: Challenge, Competition, Live Event, Major Update, New Season, Premiere, Special Event. SnowWay events are
  **Special Event** (limited-time moments). Use **Major Update** only for a real new feature, never for bug fixes.
- Purpose (for targeting only, never shown): all users, attract new users, keep active users informed, or bring back
  lapsed users.
- Deep link: a universal link (recommended) or a custom URL, with no URL shorteners. Test it by tapping it in Notes.
  Guideline 2.3.13 requires the link to land on the right place ([Guidelines](https://developer.apple.com/app-store/review/guidelines/)).
- Wording that gets rejected: specific prices, "best" or "#1", filler like "game event", ALL CAPS, "!!", a call to
  action as the name, general app promotion, and text or logos in the media. Media must have no borders or gradients,
  and you must own or license it.
- Where events show: on the product page (soonest first, high priority first); in search with your app, **only for
  people who already downloaded it** (others see screenshots); as their own search results; and in Today, Games and
  Apps editorial. People can ask to be reminded when an event starts.
- Event names may or may not count for search. AppTweak says names are less likely to be indexed
  ([AppTweak](https://www.apptweak.com/en/aso-blog/what-are-in-app-events-how-do-they-impact-aso)). Write them for
  people. (AppTweak also says 5 can be live at once. Apple's page says 10, and Apple's number is the one to use.)

**What this means for SnowWay:** events mostly re-engage people who already have the app, and they give you something
to nominate for featuring. They don't replace screenshots for new users. Use them for the 4 big US ski weekends and
for real named storms. Calendar in section (b).

---

## 2. Custom product pages (CPPs)

**Rules and limits**
- Up to 70 per app, raised from 35 on 2025-10-29 ([Apple CPP](https://developer.apple.com/app-store/custom-product-pages/), [iClarified](https://www.iclarified.com/98906/apple-expands-app-store-marketing-tools-with-more-custom-pages-offer-codes)).
- Each page can have its own screenshots, app previews, promotional text and keywords. Each gets a unique URL and can
  be localized. It can use approved assets from Asset Library ([configure CPPs](https://developer.apple.com/help/app-store-connect/create-custom-product-pages/configure-multiple-product-page-versions)).
- **Keywords:** you can only assign keywords that are in your latest approved version's keyword field. Give each page
  its own set. A page shows in search only after it's approved and set to visible (same source; also [App Store search](https://developer.apple.com/app-store/search/)).
- **Deep link:** pressing Open on the page sends iOS 18+ users to that content. The link must be approved first (same source).
- Pages work on iOS 15 and later. Metrics show after 5 first-time downloads. Apple says on average they lift conversion
  by 2.5 percentage points over a 1.6% default ([Apple CPP](https://developer.apple.com/app-store/custom-product-pages/)).

**SnowWay pages, in order** (deep links go live when 1.0.2 turns on universal links):

| Page | Assigned keywords | Deep link | Screenshots | Promo text idea | Where the URL goes |
|---|---|---|---|---|---|
| Ikon | `ikon` | `https://snowway.app/ikon-pass-resorts` | Rankings filtered to Ikon first, then alerts, widget, crew | "See which Ikon resorts get the most snow this week." | /ikon-pass-resorts "Get the app" |
| Epic | `epic` | `https://snowway.app/epic-pass-resorts` | Same, filtered to Epic | "See which Epic resorts get the most snow this week." | /epic-pass-resorts, /epic-day-pass |
| Crew | `crew`, `trip` | `https://snowway.app/crew/new` | Crew screen first: "Where can we all ski?" | "One link for the group chat. See where your crew can all ski." | Every /crew/:token page, crew share text |
| Indy (after the above) | `indy` | `https://snowway.app/indy-pass-resorts` | Filtered to Indy | | /indy-pass-resorts |
| Holiday (seasonal, no keywords) | none | `https://snowway.app/best-ski-resorts-for-christmas` | Rankings plus storm alert | Holiday copy | /best-ski-resorts-for-christmas, holiday emails |
| Regions: Colorado, Utah, Tahoe (after 1.0.3) | `colorado`, `utah`, `tahoe` | The matching region page | Rankings for that region | | Region pages |

Regional pages need those words in the keyword field first, so they wait for the 1.0.3 keyword fix (section 9).
**Judgment:** start with Ikon, Epic and Crew. They match words people really search, the keywords are already
approved, and the web pages to link from already exist.

---

## 3. Product page optimization (A/B tests)

- Up to 3 treatments against the original. One test at a time, for up to 90 days. You choose how much traffic goes to
  the test. You can test icon, screenshots and previews. Apple's estimator aims for 90% confidence. You can't change a
  test once it starts. Shown on iOS 15+ ([PPO](https://developer.apple.com/app-store/product-page-optimization/)).
- Treatments now have a Header and Search Results tab, so the new creative assets can be tested too ([Adapty](https://adapty.io/blog/app-store-asset-library/), third party).
- Apple publishes no traffic minimum. The duration estimator in App Store Connect tells you.

**What SnowWay should do (Judgment):** don't start a test until App Analytics shows a steady weekly count of product
page views. Then run **one** treatment (fewer treatments finish faster) on screenshot 1: the current "Where's the
powder this week?" against a crew-first or alert-first version. If the estimator says more than 6 weeks, skip it this
season. Put the effort into CPPs and events instead.

---

## 4. Asset Library, product page header and search results asset

**What they are:** new image or video "creative assets" shown at the top of the product page (header) and in search
results, on iOS 27 and iPadOS 27 and later. They launched 2026-10-05 with a preview tool and Asset Library, where you
upload assets and get them approved ahead of time ([Apple news](https://developer.apple.com/news/?id=ljpl7kyn), [Manage assets](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-your-app-store-assets/)).
They're optional. You can submit them without a new version. Roles: Account Holder, Admin, App Manager or Marketing.

**Best practices** ([Asset best practices](https://developer.apple.com/app-store/asset-best-practices/), Guideline 2.3.14 in [Guidelines](https://developer.apple.com/app-store/review/guidelines/))
- Search results: "State the obvious". Show what the app does at a glance, ideally the real interface. With no search
  asset, Apple shows your In-App Events, previews and screenshots.
- Header: one clear idea, designed for a first-time visitor. Text is OK if it's a short phrase.
- Never include prices, discounts, URLs, copyright symbols, other platforms' logos, unverifiable claims, or Apple
  awards. Keep the main art inside the safe area. Images can't have transparency. Videos loop, so they must work
  muted.

**SnowWay plan (Judgment)**
- **Search results asset (do first):** the real powder ranking on a phone, over a snowy slope photo you own. Short
  phrase: "Where's the powder this week?" (no "free").
- **Header:** a deep powder scene, or a slow 10-second loop of the rankings shuffling as a storm comes in. Keep it
  muted-safe.
- Make a winter version now. Make a spring version for March, approved ahead of time in Asset Library.

---

## 5. Promo codes and offer codes

- Free-download promo codes still exist: up to 100 per version per platform ([promo codes](https://developer.apple.com/help/app-store-connect/offer-promo-codes/request-and-manage-promo-codes)).
  Since 2026-03-26 you can't create new In-App Purchase promo codes ([Apple news](https://developer.apple.com/news/?id=gf6mgrs6), [9to5Mac](https://9to5mac.com/2025/10/29/apple-adds-new-app-store-submission-and-marketing-features-will-phase-out-promo-codes-in-2026/)).
- Offer codes discount In-App Purchases. SnowWay has none.

**Verdict: skip both.** A code for a free app adds a redeem step and changes nothing. Downloads from promo codes are
also listed as source "Unavailable" ([Acquisition](https://developer.apple.com/help/app-store-connect-analytics/acquisition/acquisition)),
so you'd lose attribution too.

---

## 6. Featuring nominations

- Where: App Store Connect, Nominations. Types: App Launch, App Enhancements, New Content. You can attach an In-App
  Event (Apple recommends attaching it early) and up to 5 supporting URLs. Minimum lead time is 3 weeks. CSV bulk import
  submits right away ([nominate help](https://developer.apple.com/help/app-store-connect/manage-featuring-nominations/nominate-your-app-for-featuring/)).
- Apple's getting-featured page says at least 2 weeks, and up to 3 months ahead for wider consideration. It lists what
  editors look at: UX, UI design, innovation, uniqueness, accessibility, localization, and the product page
  ([Getting featured](https://developer.apple.com/app-store/getting-featured/)).

**What to pitch.** Lead with Apple technology and one clear story:
- "Ski resorts ranked by the snow coming in the next 7 days." Powder alerts that break through Focus for 18-inch
  storms. Home Screen and Lock Screen widgets, a Control Center button, Siri App Intents ("Where's the powder in
  SnowWay?"), an Apple Watch complication, and Spotlight for resorts you've opened. No account needed.
- Crews: a group of friends sees which resorts all their passes cover. That's a fresh angle on a familiar category.
- Point to accessibility work (Dynamic Type, VoiceOver labels) only if it's real. Check it before you claim it.

| Nomination | Type | Submit by | Publish date |
|---|---|---|---|
| SnowWay launch | App Launch | **Today** | Dec 1 to Jan 15 |
| Christmas Week Powder Watch | New Content (attach event) | **Today** (under 3 weeks, try anyway) | Dec 19 to Jan 3 |
| MLK Weekend Powder Watch | New Content | Dec 18 | Jan 8 to Jan 18 |
| Presidents' Day Powder Watch | New Content | Jan 15 | Feb 5 to Feb 15 |
| Spring Break Powder Watch | New Content | Feb 8 | Mar 1 to Mar 31 |
| Next real feature (for example Live Activity for a storm) | App Enhancements | 3+ weeks before release | Release week |

Apple may email Admin, App Manager and Marketing users for promo artwork ([Getting featured](https://developer.apple.com/app-store/getting-featured/)). Watch for it.

---

## 7. Analytics

### Campaign links
- Format: `https://apps.apple.com/app/apple-store/id6840412790?pt=<PT>&ct=<token>&mt=8`. `pt` is your fixed
  provider token. You can only get it by creating one campaign link in App Store Connect. `ct` names the campaign
  ([campaign links](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/)).
- `ct`: up to 30 characters of letters, numbers, spaces and some punctuation (including `-` and `_`). It can't start or end with a space.
- Attribution: a first-time download within 24 hours of the tap. If someone taps several campaign links, the last one
  gets the credit. A campaign appears 24 hours after launch, and each metric needs at least 5 in the date range.
- Smart App Banner: add `ct` and `pt` to the banner. Apple's banner meta tag passes them in `affiliate-data`
  ([Smart App Banners](https://developer.apple.com/documentation/webkit/promoting-apps-with-smart-app-banners), [campaign links](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/)).
- The App Store sends every user to their own country's storefront automatically (same source).

### Sources
App Store search, App Store browse, Web referrer (Safari only; with a redirect chain, the last URL wins), App referrer
(Chrome on iOS and Messages count here), Institutional, and Unavailable ([Acquisition](https://developer.apple.com/help/app-store-connect-analytics/acquisition/acquisition)).
**Judgment:** `ct` on every link is the only way to see all snowway.app traffic, Chrome included, in one place.

### Product pages, In-App Events, retention, benchmarks
- CPP and PPO metrics live under Acquisition ([Analytics help](https://developer.apple.com/help/app-store-connect-analytics)).
- In-App Events: event page views, unique views, app opens, reminders, notification taps, and the downloads the event
  drove. Data shows after 5 first-time downloads ([event analytics](https://developer.apple.com/help/app-store-connect-analytics/acquisition/in-app-events)).
- Retention: Day 1 and Day 5. It **only counts users who agreed to share diagnostics and usage data**. Cells stay blank
  below privacy limits, and the page shows the opt-in rate ([App retention](https://developer.apple.com/help/app-store-connect-analytics/engagement/app-retention)).
  Expect gaps at SnowWay's volume. PostHog stays the main source for engagement.
- Peer group benchmarks compare you to apps in the same category and business model, where there's enough data. They
  use opted-in usage data only ([Peer group benchmarks](https://developer.apple.com/app-store/peer-group-benchmarks)).
  Compare SnowWay's conversion rate to the Weather peer group.
- The March 2026 analytics update added 100+ metrics, cohorts, and up to 7 filters at once ([TechCrunch](https://techcrunch.com/2026/03/25/apple-overhauls-its-app-developer-platform-with-100-new-metrics-more-tools/)).

### Weekly check (add to the growth loop, 10 minutes)
1. Total downloads, split by source type (Search, Browse, Web referrer, App referrer).
2. Campaigns: first-time downloads per `ct`. Compare with PostHog `app_install_click` by placement.
3. Product page conversion rate against the Weather benchmark.
4. Each live event: page views, reminders, opens, downloads.
5. Each CPP: impressions, conversion compared with the default page.

### SKAdNetwork and AdAttributionKit
**Skip.** They're for measuring installs from ads in other apps. SnowWay runs no ad networks. Apple Ads, if tested,
reports inside its own dashboard.

---

## 8. Ratings and reviews

- The system shows the prompt at most 3 times in 365 days. Ask when people are satisfied, after they finish something,
  without interrupting them ([ratings and reviews](https://developer.apple.com/app-store/ratings-and-reviews/)).
- SnowWay already asks after a signup or after turning on alerts, from the 3rd session on, at most once every 4 months
  (`mobile/README.md`, `SnowWayPlugin.requestReview`). That's good.
- **Add two happy moments (Judgment):** (1) right after someone joins a crew, and (2) when the app opens from a powder
  alert tap at their resort the day after the storm. Never during the first session, and never on a no-signal page.
- Replies: reply to all reviews, lowest-rated first. Note fixes in release notes. Use "Report a Concern" for spam. Turn
  on email alerts for edited reviews. Resetting the rating doesn't remove written reviews, so don't reset at this
  volume (same source).

---

## 9. Keyword field

**Rules** ([App Store search](https://developer.apple.com/app-store/search/), [product page](https://developer.apple.com/app-store/product-page/), Guideline 2.3.7 in [Guidelines](https://developer.apple.com/app-store/review/guidelines/))
- 100 characters, commas, no spaces after commas. Spaces inside a phrase are fine.
- Don't repeat words from the name, subtitle or **category**. Plurals count as duplicates. Skip "app" and filler words.
- No competitor app names, unauthorized trademarks or irrelevant terms. Apple can change keywords or reject the build.
  Leave OpenSnow and similar names out.
- Epic, Ikon and Indy are pass brands. SnowWay really filters by them, so they describe a feature rather than game
  search. They were already approved in 1.0. **Judgment:** keep them.

**Current (97 characters, 5 wasted words):**
`powder,resort,report,snowboard,epic,ikon,indy,alerts,weather,mountain,conditions,widget,crew,trip`
"powder", "alerts", "resort" and "report" are in the subtitle "Powder alerts & resort reports". "weather" is the
primary category.

**Final for 1.0.3 (99 characters, 2026-12-03; replaces the earlier proposal):**
`epic,ikon,indy,pass,resort,conditions,snowboard,snowfall,storm,colorado,utah,tahoe,crew,trip,skiing`
The live subtitle is now "Snow Report & Powder Alerts", so powder, alerts and report are already covered. This adds the
pass names and the three biggest US ski regions (which also opens up regional CPPs). It drops weather (category),
mountain, widget, totals, near and lift. **Judgment:** after 4 weeks, check Search-source downloads before tuning further.

---

## 10. Apple Ads (optional, small test)

- Basic: you pay per install, Apple targets automatically, ads show in search results only, and the cap is $10,000 per
  app per month. Advanced: you pay per tap, choose keywords, have no budget cap, and get more placements ([compare](https://ads.apple.com/app-store/help/apple-ads-basic/0001-compare-apple-ads-solutions)).
- **Judgment:** worth one cheap test, for the keyword data as much as the installs. Use Advanced with a $10/day cap
  from Dec 18 to Jan 18 (about $300). Run exact match on 8 to 10 non-brand terms ("ski forecast", "snow forecast",
  "powder alerts", "ski report", "ikon pass", "epic pass") plus "snowway". Stop any keyword above $2 per install. Use
  the CPP Ikon and Epic pages as ad variations. If it can't beat $2 per install, end it and don't renew.

---

## 11. Google Play equivalents (when the account opens)

| Play tool | Facts | SnowWay action |
|---|---|---|
| Account type | The 12-tester, 14-day closed test is required for **personal** accounts made after 2023-11-13 ([Play help](https://support.google.com/googleplay/android-developer/answer/14151465)) | Organization account (Fast City LLC), as planned. Go straight to production. |
| Store listing | Short description 80 characters. Icon 512x512 PNG, max 1024 KB. Feature graphic 1024x500 JPEG or 24-bit PNG, no alpha. 2 to 8 phone screenshots, 320 to 3840 px per side, max 8 MB. Optional YouTube video, first 30 s autoplay ([Play graphics](https://support.google.com/googleplay/android-developer/answer/9866151)) | Make the feature graphic (it doesn't exist yet). Reuse the iOS screenshot order. |
| Custom store listings | Up to 50. Target by country, pre-registration, unique URL, Google Ads traffic, **search keywords**, or lapsed users (28 days) and churned users ([custom listings](https://support.google.com/googleplay/android-developer/answer/9867158)) | Copy the iOS CPPs: Ikon and Epic by search keyword, Crew by unique URL. |
| Store listing experiments | One default-graphics experiment, or up to 5 localized ones at a time. Up to 2 variants. Target installs, opens or pre-registrations. Stops on its own after 6 months ([experiments](https://support.google.com/googleplay/android-developer/answer/6227309)) | After launch traffic settles, test the feature graphic first, then screenshot 1. |
| Promotional content (LiveOps) | Open to all games, but apps must meet Premium growth tools criteria ([promo content](https://support.google.com/googleplay/android-developer/answer/12929944)), which list about 800,000 monthly active users or installs ([Premium growth tools](https://play.google.com/console/about/guides/premium-growth-tools/)) | **Not eligible. Skip.** |
| Pre-registration | Up to 90 days. All pre-registered users get a notification and auto-install on launch ([pre-registration](https://support.google.com/googleplay/android-developer/answer/9084187)) | **Skip.** The build is done and the season is now. Pre-registration only delays installs. |
| Acquisition reports | Store listing visitors, acquisitions, CTR (which replaces conversion rate), **search terms**, and UTM source and campaign under "Ads and referrals" ([acquisition reporting](https://support.google.com/googleplay/android-developer/answer/9859173)) | The search terms report is free keyword data. Check it weekly next to the Apple numbers. |
| Install referrer | The UTM string in `referrer=` reaches the app. It stays available for 90 days and needs Play Store 8.3.73+ ([Install Referrer](https://developer.android.com/google/play/installreferrer)) | Optional: read it on first launch and send it to PostHog. |

---

## (b) In-App Events calendar, 2026-27 season

All events use the **Special Event** badge, no In-App Purchase, and English (U.S.). Copy follows Apple's rules: no
price words, no "best" or "#1", no all caps, and no call to action as the name. Character counts were checked against
the limits of 30, 50 and 120 ([In-App Events](https://developer.apple.com/app-store/in-app-events/)). Media has no
text and no logos. Publish date is when pre-promotion starts, at most 14 days before the start.

| # | Name (chars) | Short description (chars) | Long description (chars) | Publish | Start | End | Purpose | Deep link | Priority |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Christmas Week Powder Watch (27) | Where the snow lands over the holidays (38) | See which ski resorts get the most new snow from Christmas through New Year's. Rankings update through the day. (111) | Dec 5 (or the day 1.0.2 is approved) | Dec 19 | Jan 3 | All users | `https://snowway.app/best-ski-resorts-for-christmas` | High |
| 2 | Ikon vs Epic January Snow (25) | Which pass gets more new snow this month (40) | A month long tally of new snow at Ikon and Epic resorts. Check the score after every storm in January. (102) | Dec 18 | Jan 1 | Jan 31 | Keep active users informed | `https://snowway.app/ikon-vs-epic` | Normal |
| 3 | MLK Weekend Powder Watch (24) | Find the deepest snow before the long weekend (45) | Ski resorts ranked by new snow for MLK weekend. Filter by your pass and get an alert when a storm lines up. (107) | Dec 25 | Jan 8 | Jan 18 | All users | `https://snowway.app/` | High |
| 4 | Presidents' Day Powder Watch (28) | Find the deepest snow before the long weekend (45) | Ski resorts ranked by new snow for Presidents' Day weekend. Filter by your pass and see where your crew can ski. (112) | Jan 22 | Feb 5 | Feb 15 | All users | `https://snowway.app/` | High |
| 5 | Spring Break Powder Watch (25) | Track spring storms before your trip (36) | Spring storms can still bury the West. See which resorts get the most new snow this March, ranked by forecast. (110) | Feb 15 | Mar 1 | Mar 31 | Bring back lapsed users | `https://snowway.app/` | High |
| 6 | Sierra Storm Watch (18) (on demand) | A big storm is lining up for Tahoe (34) | Track how much new snow each Tahoe resort is forecast to get from this storm. Get an alert for your mountain. (109) | The day it's approved | Storm start minus 2 days | Storm end | Keep active users informed | The Tahoe region page | Normal |
| 7 | Ski Crew Trip Week (18) (only with a new crew feature, badge Major Update) | Plan a powder day with your friends (35) | Start a crew, share one link, and see which resorts you can all ski on your passes as the next storm lines up. (110) | When the feature ships | | up to 31 days | Attract new users | `https://snowway.app/crew/new` | Normal |

Rules for this calendar:
- **Event 2 only runs if `/ikon-vs-epic` shows a January running total.** Guideline 2.3.13 says the event must really
  happen in the app on those dates ([Guidelines](https://developer.apple.com/app-store/review/guidelines/)). If the
  page only shows the next 7 days, skip event 2.
- **Event 6 is a template.** Copy it for any named storm with a forecast of about 2 feet or more, at least 4 days out:
  "Wasatch Storm Watch", "Colorado Storm Watch", "Northeast Storm Watch". With 90% of reviews done within 48 hours
  ([App Review](https://developer.apple.com/distribute/app-review/)), 4 days of lead time is enough. Keep no more than 3
  or 4 events published at once, so each one gets attention.
- **Event 7 is out unless crews get a real new feature.** Apple calls general app awareness a poor fit.
- Every deep link must open the right screen in the app. Tap each link in Notes on an iPhone with 1.0.2 installed
  before you submit.
- Media for each event: a 16:9 card and a 9:16 detail image. Use powder photos you shot or licensed, with no text, no
  logos and no borders. Optionally add a 5 to 30 second seamless loop of falling snow.

Promotional text to rotate (170 characters max, no review needed):
- Dec 1 to Jan 3: "Holiday ski trip coming? SnowWay ranks ski resorts by the snow in the next 7 days and alerts you before your mountain gets hit. No account needed."
- Jan 4 to Jan 18: "Long weekend ahead. See which resorts get the most snow before MLK Day, filtered to your Ikon, Epic or Indy pass."
- Feb: the same, for Presidents' Day. Mar: spring break storms.

---

## (c) Assets to make: specs

| Asset | Where | Size and format | Limits and rules | Source | Count, priority |
|---|---|---|---|---|---|
| In-App Event card image | App Store | 16:9, 1920x1080 min, 3840x2160 max; .jpg/.jpeg/.png; max 500 MB | No text, logos, borders or gradients | [Creative specs](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications), [In-App Events](https://developer.apple.com/app-store/in-app-events/) | 5, high |
| In-App Event detail image | App Store | 9:16, 1080x1920 min, 2160x3840 max; .jpg/.jpeg/.png; max 500 MB | Same | Same | 5, high |
| In-App Event video (optional) | App Store | Card 16:9 or detail 9:16, same sizes; 30 or 60 fps; 5 to 30 s; .mov/.m4v/.mp4 | Autoplays and loops; must loop cleanly | Same | 1 (snowfall loop), low |
| Search results asset | App Store, iOS 27+ | 3:2, 1920x1280 to 3840x2560; .jpeg/.jpg/.png. Video: 5 to 30 s, 30/60 fps | Safe area max 2168x1030 at x 836, y 765. Muted, can't be unmuted. No transparency | [Creative specs](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications) | 1 winter + 1 spring, high |
| Product page header | App Store, iOS 27+ | 21:9, 3840x1646, .png. Video: 5 to 30 s, 30/60 fps, .mov/.m4v/.mp4 | Safe area 1646x661 at x 1097, y 493. Muted by default, can be unmuted | Same | 1 winter + 1 spring, medium |
| Universal creative asset (alternative to the two above) | Header and search | 16:9, 5244x2950, .png only | Safe area 1402x962 at x 1921, y 660 | Same | Optional |
| CPP screenshots | App Store | Same as the main product page (SnowWay uses 1206x2622 for iPhone); up to 10 screenshots, up to 3 previews of up to 30 s | Must show the app in use (Guideline 2.3.3) | [Product page](https://developer.apple.com/app-store/product-page/), [Guidelines](https://developer.apple.com/app-store/review/guidelines/) | 3 sets (Ikon, Epic, Crew), high |
| Google Play feature graphic | Play | 1024x500, JPEG or 24-bit PNG, no alpha | | [Play graphics](https://support.google.com/googleplay/android-developer/answer/9866151) | 1, needed at Play launch |
| Google Play icon | Play | 512x512, 32-bit PNG, max 1024 KB | | Same | 1 |
| Google Play phone screenshots | Play | 2 to 8; PNG/JPEG; 320 to 3840 px per side; max 8 MB; 9:16 or 16:9 | 4+ at 1080 px or more helps recommendation eligibility | Same | Reuse iOS set |

Template safe-area overlays and device previews are in the App Store Connect preview tool
([Apple news](https://developer.apple.com/news/?id=ljpl7kyn)). Make sure the art reads in Dark Mode.

---

## (d) Campaign link scheme for snowway.app

**Base (App Store):** `https://apps.apple.com/app/apple-store/id6840412790?pt=<PT>&ct=<token>&mt=8`
**With a CPP:** add `&pt=<PT>&ct=<token>` to the CPP URL that App Store Connect shows. **Judgment:** Apple doesn't say
whether `ppid` and `ct` work together. Check the token shows under Campaigns after 24 hours.
**Smart App Banner:** `<meta name="apple-itunes-app" content="app-id=6840412790, affiliate-data=ct=web-banner&pt=<PT>">`
([Smart App Banners](https://developer.apple.com/documentation/webkit/promoting-apps-with-smart-app-banners)).

**Token rules:** lowercase, `channel-placement`, 30 characters max ([campaign links](https://developer.apple.com/help/app-store-connect-analytics/acquisition/campaign-links/)).
Each metric needs at least 5 in a date range before it shows, so keep the number of tokens small. Don't make one token
per resort.

| Placement | Current code hook | `ct` token | Play `utm_source` / `utm_campaign` |
|---|---|---|---|
| Header "Get the app" button | `_header.html.erb`, placement `header` | `web-header` | `snowway_web` / `web-header` |
| /app page button | `get_app.html.erb`, placement `app_page` | `web-apppage` | `snowway_web` / `web-apppage` |
| Safari Smart App Banner | `layouts/application.html.erb` meta tag | `web-banner` | n/a (iOS only) |
| Powder alert prompt on resort pages | `_push_alert.html.erb` | `web-alert` | `snowway_web` / `web-alert` |
| Crew pages (/crew/:token) | `crews/show.html.erb` | `web-crew` (use the Crew CPP) | `snowway_web` / `web-crew` |
| Storm share cards | `_share_storm.html.erb` | `web-share` | `snowway_web` / `web-share` |
| Guides and articles (/ski-apps, gear guides) | guide partials | `web-guide` | `snowway_web` / `web-guide` |
| Ikon and Epic pass pages | pass_resorts pages | `web-pass` (use the Ikon/Epic CPP) | `snowway_web` / `web-pass` |
| Holiday page | /best-ski-resorts-for-christmas | `web-holiday` (use the Holiday CPP) | `snowway_web` / `web-holiday` |
| llms.txt app link (AI answers) | `llms/index.text.erb` | `ai-llms` | `snowway_ai` / `ai-llms` |
| Welcome email | | `em-welcome` | `snowway_email` / `em-welcome` |
| Weekly powder report email | | `em-weekly` | `snowway_email` / `em-weekly` |
| Powder alert email | | `em-alert` | `snowway_email` / `em-alert` |
| Instagram bio link | | `so-ig-bio` | `instagram` / `so-ig-bio` |
| Instagram posts and stories | | `so-ig-post` | `instagram` / `so-ig-post` |
| Reddit | | `so-reddit` | `reddit` / `so-reddit` |
| Facebook, X, TikTok, Bluesky, YouTube | | `so-fb`, `so-x`, `so-tiktok`, `so-bsky`, `so-yt` | same pattern |
| QR code (stickers, flyers) | | `qr-sticker` | `qr` / `qr-sticker` |

**Google Play link format:**
`https://play.google.com/store/apps/details?id=app.snowway&referrer=utm_source%3Dsnowway_web%26utm_medium%3Dbutton%26utm_campaign%3Dweb-header`
Play Console reads `utm_source` and `utm_campaign` and shows them under "Ads and referrals"
([acquisition reporting](https://support.google.com/googleplay/android-developer/answer/9859173), [Install Referrer](https://developer.android.com/google/play/installreferrer)).

**How to build it (later, as its own change, with the UX gate and tests):** give `AppLinks.app_store_url` an optional
`ct` and a `APP_STORE_PT` env var. Pass the placement the button already sends to PostHog (`app_install_click`) as the
token, and add `affiliate-data` to the Smart App Banner meta tag. Then PostHog clicks and App Store Connect downloads
line up by the same name.

---

## (e) What not to bother with, and why

| Skip | Why |
|---|---|
| Promo codes | The app costs nothing, so a code only adds a step. Code downloads are also listed as "Unavailable" in sources ([Acquisition](https://developer.apple.com/help/app-store-connect-analytics/acquisition/acquisition)). |
| Offer codes, win-back offers, In-App Purchase promos | SnowWay has no In-App Purchases. |
| SKAdNetwork and AdAttributionKit | Only needed for ad networks. SnowWay runs none. |
| PPO tests before steady weekly page views | Apple's estimator will show months-long runs. Use CPPs and the search asset instead ([PPO](https://developer.apple.com/app-store/product-page-optimization/)). |
| An In-App Event for every storm or every day | Apple calls repetitive daily content and general awareness poor fits ([In-App Events](https://developer.apple.com/app-store/in-app-events/)). Save events for big storms and the 4 holiday weekends. |
| Competition, Challenge or Live Event badges | SnowWay has no ranking, rewards or shared real-time experience, which those badges require (same source). |
| Competitor names (OpenSnow and others) in keywords | Guideline 2.3.7 bans them and it's a common rejection reason ([Guidelines](https://developer.apple.com/app-store/review/guidelines/)). |
| Keywords in promotional text | It doesn't affect search ([product page](https://developer.apple.com/app-store/product-page/)). |
| Resetting the rating summary | Low volume. Fewer ratings look worse, and written reviews stay anyway ([ratings and reviews](https://developer.apple.com/app-store/ratings-and-reviews/)). |
| Google Play promotional content (LiveOps) | Apps need Premium growth tools eligibility, about 800,000 users or more ([Premium growth tools](https://play.google.com/console/about/guides/premium-growth-tools/)). |
| Google Play pre-registration | It only delays installs during the season ([pre-registration](https://support.google.com/googleplay/android-developer/answer/9084187)). |
| Apple Ads Basic | You can't choose keywords or see keyword data ([compare](https://ads.apple.com/app-store/help/apple-ads-basic/0001-compare-apple-ads-solutions)). If you test ads, the small Advanced test teaches more. |
| Localizing store pages this season | The audience is US skiers. Revisit for Japan only if the Japan resort pages start pulling traffic. |

## Custom product pages with keywords (submitted 12/12)
Five pages, one review submission (no app version in it): Snow Forecast (resort, conditions, snowfall, storm),
Trips with Friends (crew, trip, skiing; deep link /crew/new), Colorado, Utah and Tahoe (one state keyword each).
Each has its own promo text; iPhone screenshots copied from Epic Pass or Ski Crews, iPad set added from the Asset
Library. Deep links copied from Epic Pass were cleared. Only approved pages can be copied.
After 2.1 is live: add powder, mountain and alerts to Snow Forecast, friends to Trips with Friends, mountain to the
state pages, and make a Ski Tracker page (tracker, map, snowboard).

**12/12: all 5 approved and live on apps.apple.com.** Public links (ppid from each page's Copy Link):
Snow Forecast e9106f10-34c9-474d-b6d5-5bb8c902fa33, Trips with Friends b51f4573-74d6-4b50-95f0-5be01dcadd17,
Colorado 5b2ab6d4-e989-40f2-a8f1-7fcd31fdc3e3, Utah fcaf52f7-f527-4d37-a816-f1d820d2b526,
Tahoe 6729df62-3450-4822-84f1-8bc6f949d06e. Base: https://apps.apple.com/app/id6840412790?ppid=<ppid>.
Bug found and fixed the same day: AppLinks used App Store Connect's internal page IDs (from its URLs) since 12/1,
which open the default page. Real ppids: Epic aadcfa12-4621-4fdc-b5ce-ef192339dab6, Ikon
f3a104cc-f10b-47bc-a358-e49a343f2605, Ski Crews 3af9f830-93c6-448b-92b5-ad69f2dd8ee8. Colorado, Utah and Tahoe
site pages now link to their state page. So per-page install counts before 12/12 don't mean anything.
