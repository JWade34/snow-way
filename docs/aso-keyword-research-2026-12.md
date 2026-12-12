# App Store keyword research, 2026-12-11

How we picked the 2.1 title, subtitle and keywords. Redo this before every version that changes them.

## Sources
- **Difficulty and our rank:** Apple's public iTunes Search API (US store, top 200 per term), run 12/11 from a
  one-off Python script. For each term: our position, the median rating count of the top 10,
  and how many top 10 apps have fewer than 50 ratings ("weak"). A term with many weak apps in the top 10 is one a new
  app can win. The API order is close to, but not exactly, the App Store app's order.
- **Demand proxy:** Google Ads US monthly search volume (DataForSEO, Nov 2026, with 12-month history). This is web
  search, not App Store search. Use it for relative demand only.
- **Missing:** Apple's own App Store popularity scores (1 to 100). They come free from the Apple Ads keyword tool, which
  needs an Apple Ads account (Justin: sign up at ads.apple.com; you don't have to run an ad). When it exists, check the
  shortlist below against it.

## Where we stand (live 2.0, 0 ratings)
Title "SnowWay: Ski Snow Forecast". With 0 ratings we don't show in the top 200 for the big terms (snow forecast,
snow report, ski app, ski tracker). Ratings and downloads drive rank more than words, so the rating asks in 2.1 matter.

We already rank: powder #2, powder forecast #17, ski forecast #25, plan ski trip #27, ski trip planner #28, colorado
ski #30, ski trip #31, ski crew #34, tahoe ski #35, utah ski #38, group ski trip #39, ikon #47, ikon pass #59.

## The terms (Google US volume per month, Nov / Jan peak; App Store competition)
| Term | Google Nov | Jan peak | Our rank | Top 10 median ratings | Weak in top 10 | Read |
|---|---|---|---|---|---|---|
| snow forecast | 60,500 | 301,000 | none | 1,094 | 5 | Huge demand, beatable field. Keep in title |
| snow report | 12,100 | 33,100 | none | 2,531 | 3 | Huge demand. Put in subtitle |
| snow totals | 6,600 | 201,000 | none | 4,038 | 2 | OnTheSnow owns it. Free via title + keyword pairing |
| ski report / ski conditions | 2,900 | 5,400 | 82 / none | 568 / 2,810 | 5 / 2 | "report" in subtitle covers ski report |
| ski app / skiing app | 1,600 | 5,400 | none | 680 / 8,751 | 5 / 1 | Slopes owns it. Comes with ratings |
| ski tracker (+ app) | 720 | 1,900 | none | 797 | 3 | Worth it: "tracker" in subtitle |
| ski forecast | 480 | 880 | 25 | 1,094 | 5 | Title covers it |
| snow alerts | 480 | 2,900 | 71 | 2,037 | 2 | Keep "alerts" |
| ski trip planner / plan ski trip | 390 | 260 | 28 / 27 | 4,043 / 2,810 | 2 / 1 | #1 has 0 ratings. Add "planner" |
| family ski trip | 320 | 320 | none | 1,650 | 2 | Games fill it. Skip |
| group ski trip | 210 | 210 | 39 | 1,650 | 3 | Already ranking via trip |
| snowboard app | 260 | 480 | none | 2,768 | 2 | Keep "snowboard" |
| ski journal / ski log | 210 / 20 | 320 / 50 | 131 / none | 5,073 / 1,955 | 4 / 4 | "log" is 3 letters. Add |
| ski gps | 90 | 110 | none | 680 | 3 | Add "gps" (we track with GPS) |
| ski with friends / ski friends | 70 / n.a. | 170 | none | 2,719 / 1 | 3 / 9 | Weak field. Add "friends" |
| ski crew | 20 | 40 | 34 | 5 | 7 | Small but ours to take. Keep "crew" |
| powder alert(s) | 50 | 70 | 62 / 120 | 1 / 0 | 7 / 8 | Weak field. Keep powder + alerts |
| powder forecast | 30 | 90 | 17 | 25 | 7 | Keep |
| ski map | n.a. | n.a. | none | 5 | 7 | Weak field, we have trail maps for 363 resorts. Add "map" |
| epic pass app / ikon pass app | 390 / 170 | 1,000 / 880 | 97 / 59 | 57,720 / 490 | 0 / 2 | Keep epic, ikon, pass (our pass pages) |
| indy pass | 33,100 | 60,500 | none | 16,552 | 2 | People want the Indy app. Drop "indy" |

## Recommendation for 2.1 (Apple counts each word once across title, subtitle and keywords)
- **Title (30):** keep "SnowWay: Ski Snow Forecast" (26).
- **Subtitle (30):** "Report, Tracker & Trip Planner" (30), instead of "Snow Report & Ski Tracker", which repeats "snow"
  and "ski" from the title and wastes 8 characters. Pairs with the title to make snow report, ski report, ski tracker,
  snow forecast, ski trip planner.
- **Keywords (99 of 100):**
  `epic,ikon,pass,resort,powder,alerts,snowboard,colorado,utah,tahoe,crew,friends,vertical,map,log,gps`
  Dropped: indy, trip (now in subtitle) and storm (powder and alerts cover it; not measured).
- **Promo text** (not indexed, people read it): name trips with your crew, family or friends.
- **After 2.1 is live 2 weeks:** rerun this table and compare our ranks.

## Weather terms (added 12/11, same method)
| Term | Google Nov | Jan peak | Our rank | Top 10 median ratings | Weak in top 10 | Read |
|---|---|---|---|---|---|---|
| snowfall forecast | 60,500 | 301,000 | 17 | 25 | 7 | Best find: big demand, weak field. Add "snowfall" |
| mountain forecast / weather | 14,800 | 22,200 | 94 / none | 871 | 5 | Steady all year. Add "mountain" (pairs with "forecast" in the title) |
| snowpack | 2,400 | 6,600 | 118 | 5 | 7 | Weak field, fits our SNOTEL data. Next candidate |
| snow alert | 480 | 2,900 | 31 | 124 | 5 | Covered by title snow + alerts |
| snow day forecast / predictor | 4,400 | 165,000 | 85 / 98 | 15 to 34 | 6 to 7 | Students asking about school closings, not skiers. Skip |
| snow radar | 3,600 | 40,500 | none | 39,729 | 3 | Radar apps own it. Skip |
| winter storm / storm tracker | 246,000 / 18,100 | 2.7M / 90,500 | none | 10k to 82k | 0 to 1 | Huge weather apps own it. Skip |
| weather alerts | 14,800 | 60,500 | none | 1M+ | 1 | Skip |
| avalanche forecast | 590 | 2,900 | 60 | 17 | 7 | Weak, but we don't forecast avalanches. Skip |
| lake effect snow | 40,500 | 110,000 | 79 | 2,272 | 2 | News searches. Skip |

**Updated 2.1 keywords (100):**
`epic,ikon,pass,resort,powder,alerts,snowboard,colorado,utah,tahoe,crew,friends,map,snowfall,mountain`
Swapped out log, gps and vertical (Google: ski log 20, ski gps 90 a month) for snowfall and mountain.
Saved in App Store Connect on the 2.1 page 12/11.

## Custom product pages with keywords (12/11)
A custom product page can be assigned keywords, but only from the **live** version's keyword list. Plan once 2.1 is
live: one page per search intent, each leading with the matching screenshots: Snow Forecast (snowfall, mountain,
powder), Ski Tracker (tracker, snowboard, map), Trips with Friends (crew, friends, trip planner), and Colorado, Utah
and Tahoe. Creating new pages is blocked until Justin accepts Apple's updated agreement (App Store Connect > Business).

## Website
Google treats "snowfall forecast" and "snow forecast" as one search; /snow-forecast-map and the resort pages already
target it, and resort weather pages already say "Mountain Forecast". Snowpack was the open web gap: the other 12/11
session ships /ski-resort-snowpack (SNOTEL depth, snow water and NRCS median).
