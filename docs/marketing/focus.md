# Focus for the page routines (set by the growth lead)

The Monday loop, the daily content routine and the Thursday run read this first. Pick work from here before anything
else, as long as it passes the normal rules (guard, sources, UX gate, tests). Updated 2026-12-14 (Monday review), daily notes 12/15 and 12/16, Thursday review 12/17 in #0, #1 and #7. Daily note 12/18 in #0 and #12. Daily note 12/19 in #0 and #10. Daily note 12/20 in #0 and #10. Monday review 12/21 in #0, #1, #7 and #10. Daily note 12/22 in #0, #7 and #10. Daily note 12/23 in #0, #7, #10 and #13. Thursday review 12/24 in #00, #0, #1, #7, #10 and #13. Daily note 12/25 in #0 and #10. Daily note 12/26 in #0 and #10. Daily note 12/27 in #0 and #10. Monday review 12/28 in #00, #0, #1 and #10. Daily note 12/29 in #0, #1, #10 and #13. Daily note 12/30 in URGENT, #0, #1 and #10. Thursday review 12/31 in URGENT, #0, #1, #7 and #10. Daily note 1/1 in URGENT, #0, #1, #7 and #10. Daily note 1/2 in URGENT, #0, #1, #7 and #10.

<!-- RECOVERY START (owned by bin/google-recovery; the growth lead leaves this block alone) -->
## RECOVERY: today's one Google move (do this before anything below, except a wrong fact on a live page)
**Sat 1/2: build or finish the forecast scorecard as a proposal branch.** Push `claude/proposal-2027-01-01-forecast-scorecard`, not main.
**Look for that branch first** (`git fetch origin`, then `git branch -r`). If it exists, check it against this brief and finish what is missing. If
not, build it under that same name. Either way, say in the routine's final report whether the branch was pushed.
One page, /forecast-scorecard, showing what we forecast against what the snow stations measured, from ForecastSnapshot and SnowObservation
(production has rows since 12/10; use fixtures or seeded rows locally). By resort, 1, 3 and 5 days ahead (`lead_days`), average miss in
inches, and whether we ran high or low. Show how many days are behind each number and hide any number with fewer than 10. Say plainly
where we were wrong. No affiliate links on it.
Get these right, or the scores will be wrong:
- **SNOTEL rows have no `new_snow_in`.** New snow on day D is depth on D+1 minus depth on D, never below 0. Skip the day if either reading is
  missing. Snow settles, so this undercounts and makes us look like we ran high. Say so on the page.
- **NOAA rows are a morning reading of the past 24 hours,** so most of that snow fell the day before. Line the days up before
  scoring, state the rule on the page, and test it. Keep the two station types apart, not in one average.
- **Dry days flatter us.** Leave out days when both the forecast and the station were under 1 inch, and show how many were left out.
- **Height:** score `snowfall_inches`, not the summit number, and say the station may sit lower or higher than the lifts.
- **Don't copy the day rule in PassSnowTally.** It counts a SNOTEL gain on the later date. That is fine for a month total, but one day off here.
- **Whose forecast:** our numbers come from Open-Meteo, as /about says. Say the page scores the forecast SnowWay shows, and name the source.
**Lead with an all-resorts table** (added 1/1): one average miss per station type, at 1, 3 and 5 days ahead, with the count of resort-days
behind it. Snapshots start 12/10, so a 5-day score has at most about 18 days per resort before dry days come out, and many
resorts won't reach 10 yet. Say that nearby resorts share storms, so resort-days are not all separate tests. Resort rows go below it.
Seeded numbers are not real scores: mark the screenshots "sample data" and quote none of them anywhere. If too few resorts pass the
10-day rule, the page says "not enough days yet".
Tests, UX gate, and phone and desktop screenshots in docs/proposals/2027-01-01/.
Done when the branch is pushed, tests are green, and Justin can look at the screenshots and say yes.
Rules: no new pages on main, one change a day, no batches. Full runbook: docs/growth/google-recovery-agent.md.
<!-- RECOVERY END -->

## Why
Goal: 1,000 people we can reach by 12/31 (docs/marketing/goals.yml). We are at 121 (12/14; about 100 without the unverified 21-crew burst). Checkpoint 1 (200) missed. Signups beat traffic right now:
a change that turns visitors into email signups or app installs is worth more than a new page this month.

## URGENT 1/2: Mountain High shows about 3 feet of new snow that the resort doesn't report (do this first)
**What the page says (read 5:40 AM MT 1/2):** /resorts/mountain-high says "24.8" of new snow in the last 24 hours" and "Already fallen: 34.1" of new snow in the last 48 hours". /where-is-it-snowing puts it
#1 in "Fresh snow in the last 48 hours". Mountain High has no snow station, so both numbers come from the Open-Meteo model.
**What the resort says:** new snow in 7 days 1", base 18 to 28" (https://mthigh.com/site, same time). That 1" may be from before Friday's snow, so don't copy it as the storm total. The weather service expected 12 to 20" in all.
12 of this page's 15 visitors in the last 7 days came from ChatGPT (PostHog), so the wrong number can get repeated.
**Fix today:** (1) Take modelled snow out of "new snow", "already fallen" and the "Fresh snow in the last 48 hours" list wherever there is no station. Show it only as "forecast called for", or leave it out. Snow Valley (26.6") and any other
resort in that list with no station have the same problem. (2) The "Second opinion, Jan 1" note on Mountain High is over. Remove it.
(3) Opening status, read before opening time 1/2, so recheck after 9 AM PT:
- **Sierra-at-Tahoe:** "Sierra plans to reopen Saturday, January 2" (posted Fri 4:07 PM, https://www.sierraattahoe.com/weather-snow-report/). Our page already says open. A plan is not a confirmed opening.
- **Mountain High:** its site lists 7 lifts, with West 9 AM to 10 PM (https://mthigh.com/site).
- **Lee Canyon:** News 3 says all lifts closed for the rest of Friday (https://news3lv.com/news/local/fresh-snow-draws-new-years-day-crowds-to-lee-canyon-creates-travel-challenges). Avalanche work runs through Sunday.
- **Open or planning to be, from their own sites:** Sugar Bowl (all 10 lifts planned), China Peak (all lifts planned), Homewood (one chair showed Delayed at 4:30 AM). Bear Valley had a power outage Friday and ran 2 lifts.
- Not readable by our tools: Palisades, Mammoth, Dodge Ridge. Not checked: Heavenly, Kirkwood, Northstar.
(4) /ski-resorts-near/las-vegas still says "As of December 13, 2026". Recheck it.
**Still open from 1/1:** the closures were fixed 1/1 (b3951e5) but expired at midnight a third time, and the Tahoe page says "10 of 10 open" again. When a closure ends with no newer check, say "closed <date>, check the resort for today".

**Forecast check, 5:35 AM MT 1/2.** Our 7-day number vs the weather service grid through Fri 1/8 (api.weather.gov). Heights differ, so read it as a flag, not a score:
| Resort | SnowWay | Weather service | Grid height |
|---|---|---|---|
| Mt. Baker (#1) | 56.2" | 44" | 4,265 ft |
| Crystal (#3) | 45.1" | 48" | 5,233 ft |
| Sugar Bowl (#4) | 42.7" | 39" | 6,982 ft |
| Palisades (#7) | 35.9" | 32" | 6,283 ft |
| Stevens Pass (#10) | 31.5" | 39" | 4,879 ft |
| Kirkwood (#11) | 30.0" | 61" | 8,268 ft |
| White Pass (#12) | 29.4" | 33" | 4,623 ft |
Most are close today. **Kirkwood is the one to look at: we show half of what the weather service does.** The second opinion for the top 10 resorts (12/31 URGENT, step 2) is still not built.

## 00. The 12/15 prune also took us out of ChatGPT (new 12/24, WAITS ON JUSTIN'S OK, proposal 37)
**What happened:** the pages pruned 12/15 carry `<meta name="robots" content="noindex, follow">`, which applies to every
engine. OpenAI says the noindex tag is how a page is kept out of ChatGPT search
(https://help.openai.com/en/articles/12627856-publishers-and-developers-faq, seen in search results 12/24).
**The numbers (PostHog, visitors with utm_source=chatgpt.com, Denver days):** pruned page types (weather, webcams,
trail-map, things-to-do, snowmobile towns, and the pass and town forecasts not on the keep list) had 16, 19, 21 and 25
visitors on 12/11 to 12/14 and 22 on 12/15. Then 2, 3, 3, 2, 3, 2, 0 and 1 on 12/16 to 12/23. By page, 12/7 to 12/14 vs
12/16 to 12/23: 63 pages that are noindex today went 111 to 16 visitors (sum of per-page counts); 16 indexed pages we
compared went 52 to 53. Wrightwood, our old #1, went 23 to 0. So the ChatGPT "dip" of 12/16 was mostly this. It is a
before and after comparison, not a controlled test, but the timing and the split are hard to explain another way.
**The fix, once Justin says yes:** on those templates swap the all-engine robots noindex for the googlebot-only noindex the
site already uses since 12/22 (GoogleCore in layouts/application.html.erb). Google still sees only the 293 pages. Put the
pages back in /sitemap-all.xml, IndexNow and the Bing submit (they were removed from SitePages). Templates: snow_places,
winter_towns, snowmobile_rentals, resorts/weather, resorts/_link_page. Leave crews, plans, trips, /stay and admin alone.
**Measure:** ChatGPT visitors to those page types, 14 days after, vs 2 a day now. Check robots and googlebot tags live after.

**12/28, more evidence, still waiting on Justin:** /big-bear-snow-forecast is hidden from Google only (googlebot noindex, robots
index, checked live 12/28) and it tied for our #1 ChatGPT page last week (25 ChatGPT visitors in 7 days). So the Google-only tag does
not cost ChatGPT visits. The pages with the all-engine tag got 0 to 2 ChatGPT visitors a day from 12/19 to 12/27.

## 0. Google traffic fell off a cliff (new 12/14, before anything else)
**12/20, Justin approved: no new pages of any kind** until Google recovers (bike park and snowmobile town pages also left search 12/20, docs/growth/prune-proposal-2026-12-15.md). **12/15, Justin approved: no new template pages** (no new cities, passes, towns, near-me pages, state or resort
subpages) until Google recovers. Daily runs improve existing pages, fix facts, or do outreach. Manual actions and
Security issues both "No issues detected" (Search Console, 12/15). Prune list for Justin's OK:
docs/growth/prune-proposal-2026-12-15.md.

PostHog visitors from www.google.com by day (Denver): 12/9 46, 12/10 33, 12/11 26, 12/12 8, 12/13 1. Total visitors
186 to 100. The drop is on every page, not a few (ski-boot-bag 8 to 1, ski-size-chart 7 to 0, home 7 to 0,
best-time pages to 0). Bing and ChatGPT referrals still show up, so referrer tracking works. Search Console agrees in
direction: last 7 days 220 clicks vs 428 the 7 before (loop.json `focus_clicks.all`, through 12/13).
Live checks 12/14: robots.txt allows Google; home, /ski-size-chart, /best-places-to-ski-in-december and
/guides/best-ski-brands return 200 to Googlebot with `index, follow` and self canonicals. A live US Google search for
"best places to ski in december" (we averaged position 7.8) has no snowway.app result in the top 30, and a search for
"snowway.app" returns no snowway.app result at all (DataForSEO, 12/14).
Check, in this order: (1) Search Console > Security & Manual actions. (2) Page indexing report and URL Inspection on
the home page and /ski-size-chart. (3) What shipped 12/10 to 12/12 that touches every page: 20 city snow forecast pages
and the /city-snow-forecasts hub (f04b0a9), weather pages rebuilt to target "<town> weather" (a55c0d8), home fresh-snow
list, header changes (c52b835, 1ee6be4), new icon. (4) Rendered HTML for Googlebot on a phone UA (blank body, a
redirect, or a JS error would do this). Write what you find in RESUME-HERE.md and here. Do not mass-revert without a
cause. Google is the source of about half our visitors and most of our signups.

**12/15 update (growth lead):** Still down, not recovering. PostHog Google visitors (Denver days): 12/14 0. Total visitors
117. GSC agrees: last 7 days through 12/14 162 clicks vs 418 the 7 before (loop.json `focus_clicks.all`), position 16.1
vs 14.4. The PostHog and GSC numbers match (PostHog Google 12/8 to 12/14 = 167), so this is a real loss, not a tracking
gap. Direct visits did not rise to make up for it (deep-page direct entries 64 to 109 a day before, 94 on 12/14).
Not a deindex: a live `site:snowway.app` Google search (DataForSEO, 12/15) still returns snowway.app pages (home,
/snowmobile-rentals, resort webcam pages). So it looks like a ranking drop across the site, not a removal or manual
block. Google Search Console > Manual actions is still the first check (Justin, not done yet). Bing is fine: 826
pages in its index, Bing submit sent 97 today.

**12/16 update (growth lead):** Still down. PostHog Google visitors (Denver days): 12/15 1. Total visitors 116.
GSC (loop.json `focus_clicks.all`, through 12/15): last 7 days 116 clicks vs 392 the 7 before, position 17.0 vs 14.3,
impressions 30,671 vs 85,121. The prune (noindex on weather, webcam, trail-map, place and town pages) went live 12/15,
so judge it from about 12/22 on, not before. Side effect for outreach: Red Mountain, Vail and Teton pass pages are now
noindex (checked 12/16); Thompson Pass is still indexed. New pitches should link indexed pages only.

**12/17 update (Thursday review):** Worse, not better. GSC (loop.json `focus_clicks.all`, through 12/16): last 7 days 68
clicks vs 360 the 7 before, impressions 19,954 vs 83,952, position 17.0 vs 14.7. PostHog Google visitors 12/16: 2.
Still judge the prune from 12/22. ChatGPT is the only source that grew (1,290 referrals in 28 days, 1,141 on 12/14),
so #1 below matters more than anything else the routines can do this week.

**12/18 update (growth lead):** Worse again. GSC (loop.json `focus_clicks.all`, through 12/17): last 7 days 38 clicks
vs 337 the 7 before, impressions 10,668 vs 81,726, position 18.5 vs 15.0. PostHog Google visitors 12/17: 0.
**New worry: ChatGPT visits are falling too.** PostHog unique visitors from chatgpt.com by Denver day: 12/14 56, 12/15 44,
12/16 26, 12/17 18 (the 28-day total in loop.json is still 1,307 and lags). Total visitors held at about 100 a day.
Worth a look by the routines: did the top ChatGPT landing pages change (#1 list below) or did any of them go noindex in
the 12/15 prune? /wrightwood-snow-forecast and /lake-tahoe-snow-forecast are the first to check. Bing submit sent 0 again
today ("daily quota already used", see #7).

**12/19 update (growth lead):** Google is near zero. GSC (loop.json `focus_clicks.all`, through 12/18): last 7 days 8
clicks vs 334 the 7 before, impressions 2,751 vs 78,780, position 24.3 vs 15.2. PostHog Google visitors 12/18: 2.
ChatGPT stopped falling: sessions from chatgpt.com by Denver day 12/16 26, 12/17 18, 12/18 20. Total visitors held at
about 110 a day. Still judge the prune from 12/22. Bing submit sent 0 again ("daily quota already used"), third time.

**12/20 update (growth lead):** Google is gone, not just low. GSC (loop.json `focus_clicks.all`, through 12/19): last 7
days 1 click vs 295, impressions 486 vs 69,230, position 45.6 vs 15.4. Every bucket (resort forecast, region forecast,
near me, weather) shows 0 clicks and under 70 impressions. Impressions falling this fast looks more like pages leaving
the index than a ranking slide, so the 12/22 prune check should start with Search Console > Pages (indexed count by
day) and a live `site:snowway.app` search, before anything else. PostHog Google visitors 12/19: 0. ChatGPT sessions
12/19: 4 by first-touch referrer (method differs from 12/19's 20, so not comparable; loop.json 28-day ChatGPT total
1,335, up from 1,307 on 12/18). Total visitors about 103 a day, flat. Bing submit sent 0 again, fourth time. Bing
itself is growing: 988 pages in its index (826 on 12/15), 5,758 impressions and 79 clicks in 28 days.

**12/21 update (Monday review):** Google is at zero. GSC (loop.json `focus_clicks.all`, through 12/20): last 7 days 0
clicks and 281 impressions vs 220 and 55,080, position 41.4. PostHog Google visitors: 3 in 7 days. The prune check
starts tomorrow (12/22): Search Console > Pages (indexed count by day since 12/8), then a live `site:snowway.app`.
**Bing and its partners now send far more than Google:** 84 people in 7 days (Bing 57, Yahoo 14, DuckDuckGo 11,
Ecosia 2) vs 3 from Google (PostHog referrers). Bing has 1,001 pages indexed. **ChatGPT is recovering:** visitors with
utm_source=chatgpt.com by Denver day 12/17 18, 12/18 19, 12/19 27, 12/20 31 (56 on 12/14). Use utm_source, not the
referrer domain, for ChatGPT from now on: the referrer catches only about 1 in 10.

**12/22 update (growth lead, prune check day 1):** Google is still at zero. GSC (loop.json `focus_clicks.all`, through
12/21): last 7 days 0 clicks and 168 impressions vs 162 and 41,920, position 32.4. **A live `site:snowway.app` Google
search (DataForSEO, US, 12/22) returns only 5 snowway.app pages** (home, /resorts/kicking-horse trail map, /guides/snowmobiling,
/powder-report, the trip planner guide), with depth set to 50 (12/15 it returned home, /snowmobile-rentals and resort webcam pages; count not logged). A
brand search for "snowway.app" returns no snowway.app result. That reads as pages leaving Google's index, not a ranking
slide. Live checks 12/22 with a Googlebot phone UA: home, /ski-size-chart, /best-places-to-ski-in-december,
/resorts/mammoth-mountain and /ski-resorts/lake-tahoe all return 200, `index, follow`, self canonical, no X-Robots-Tag;
robots.txt allows them. So nothing on our side blocks Google today. Next step is Justin's Search Console > Pages read
(indexed count by day, and the top "Why pages aren't indexed" reasons), then URL Inspection on home and /ski-size-chart.
Bing keeps growing: 1,015 pages in its index, 6,587 impressions and 93 clicks in 28 days. PostHog visitors from Bing,
Yahoo, DuckDuckGo and Ecosia: 12/20 22, 12/21 19. ChatGPT (utm_source): 12/19 27, 12/20 31, 12/21 32.

**12/23 update (growth lead):** Still zero. GSC (loop.json `focus_clicks.all`, through 12/22): last 7 days 0 clicks and 119
impressions vs 116 and 30,671, position 23.3. **New baseline: 12/22 is the day the recovery fix shipped** (Google list cut
to 293 pages, every templated one given its own sourced write-up, indexing requests working again, 9 on the first run). Don't
judge it on daily numbers: compare from 12/29, and don't add pages to the list before then. PostHog Google visitors 12/22: 2.
Total visitors 149 on 12/22, the most in the 9 days checked. ChatGPT 34 (32 on 12/21), Bing and partners 21.

**12/24 update (Thursday review):** Still zero. GSC (loop.json `focus_clicks.all`, through 12/23): last 7 days 0 clicks and
106 impressions vs 68 and 19,954, position 23.1. PostHog Google visitors 12/23: 0. The 12/22 fix is judged from 12/29.
Bing keeps growing: 1,054 pages in its index, 8,158 impressions and 110 clicks in 28 days. Bing, Yahoo, DuckDuckGo and
Ecosia sent about 105 people in the last 7 days vs 55 the 7 before (PostHog). ChatGPT 32 on 12/23, total visitors 100.

**12/25 update (growth lead):** Still zero. GSC (loop.json `focus_clicks.all`, through 12/24): last 7 days 0 clicks and 120
impressions vs 38 and 10,670, position 22.5. PostHog visitors 12/24: 127 in all, ChatGPT 30, Bing and partners 20, Google 2.
loop.json `indexing.bing` was null at 5:30 and 10:44 MT today, so there is no Bing index count for 12/25.

**12/26 update (growth lead):** Still zero. GSC (loop.json `focus_clicks.all`, through 12/25): last 7 days 0 clicks and 98
impressions vs 8 and 2,751, position 19.5. Judge the 12/22 fix from 12/29. Bing's numbers are back: 1,098 pages in its index,
9,317 impressions and 122 clicks in 28 days. Bing submit sent 0 again (daily quota already used). PostHog visitors 12/25: 153
in all, the most in the 10 days checked. ChatGPT 53 (30 on 12/24), Bing and partners 12, Google 2. The ChatGPT visits were
spread over about 38 pages, nearly all of them resort pages (Beech Mountain 5; Wintergreen, Jack Frost and Snowshoe 3 each).
It is one holiday, so don't read it as a trend yet. Nobody signed up on 12/25.

**12/27 update (growth lead):** Still zero. GSC (loop.json `focus_clicks.all`, through 12/26): last 7 days 0 clicks and 97
impressions vs 1 and 490, position 21.8. Judge the 12/22 fix from 12/29. Bing: 1,111 pages in its index, 9,677 impressions and
128 clicks in 28 days. Bing submit sent 0 again (daily quota already used). PostHog visitors 12/26: 154, ChatGPT 41, Bing and
partners 22, Google 2. Top ChatGPT pages 12/26: /resorts/beech-mountain 5, /donner-pass-snow-forecast 4,
/resorts/mountain-high 4. Nobody signed up on 12/25 or 12/26, on our two busiest days, so #1 (signup box) matters most.

**12/28 update (Monday review):** Still zero. GSC (loop.json `focus_clicks.all`, through 12/27): last 7 days 0 clicks and 96
impressions vs 0 and 281, position 21.7. Judge the 12/22 fix from 12/29. Everything else had its best day: 184 visitors on 12/27, the
most in the 16 days checked (ChatGPT 55, Bing and partners 33, Google 3). Last 7 days vs the 7 before (PostHog): ChatGPT 274 vs 217,
DuckDuckGo 44 vs 11, Yahoo 26 vs 14, Bing 58 vs 57. Bing has 1,128 pages in its index, 10,240 impressions and 136 clicks in 28 days,
and today's submit worked (sent 76).

**12/29, first read of the 12/22 fix (293 pages): no recovery yet.** GSC (loop.json `focus_clicks.all`, through 12/28): last 7 days 1 click
and 94 impressions vs 0 and 168, position 21.0. A live `site:snowway.app` search (DataForSEO, US, depth 50) returns 4 pages: home,
/powder-report (dated Nov 5), /ski-trip-planner and the Kicking Horse trail map (noindex now, still listed). It was 5 on 12/22. PostHog
shows 5 visitors from Google on 12/28, the most since 12/12, but too few to call. 56 different pages have been requested by
bin/index-daily since 12/22 (index-done.log). Keep the list as it is and add no pages. Next read Tue 1/5. The missing piece is still
Search Console > Pages (Justin): it says why pages are left out, and we can't see that from here.
Bing keeps growing: 1,140 pages in its index, 10,813 impressions and 152 clicks in 28 days. Submit sent 0 (daily quota already used).
Total visitors 12/28: 181 (184 on 12/27). ChatGPT 51, Bing and partners 21.

**12/30 update (growth lead):** No change. GSC (loop.json `focus_clicks.all`, through 12/29): last 7 days 1 click and 94 impressions vs 0 and 119,
position 20.9. Next read Tue 1/5. Bing: 1,153 pages in its index, 11,609 impressions and 161 clicks in 28 days. Submit sent 0 (daily quota already
used), and only 100 of the monthly quota is left. PostHog visitors 12/29: 164 (ChatGPT 46, Bing and partners 32, Google 5).

**12/31 update (Thursday review):** No change. GSC (loop.json `focus_clicks.all`, through 12/30): last 7 days 1 click and 101 impressions vs 0 and 106, position 21.0.
**The two counts disagree:** PostHog shows 21 visitors from google.com in the last 7 days vs 4 the 7 before, mostly one visit each on about 20 different pages. Search Console shows 1 click.
We don't know why, so don't call it a recovery. Next read Tue 1/5. Bing (as of 12/29): 1,166 pages in its index, 12,494 impressions and 176 clicks in 28 days.
PostHog visitors 12/30: 139 (ChatGPT 38, Bing and partners 25, Google 2). Daily visitors added up, 12/24 to 12/30 vs 12/17 to 12/23: 1,102 vs 807 (+37%). ChatGPT 314 vs 193 (+63%).

**1/1 update (growth lead):** No change. GSC (loop.json `focus_clicks.all`, through 12/31): last 7 days 1 click and 88 impressions vs 0 and 120, position 22.8. Next read Tue 1/5; page by page detail is in the
RECOVERY block. Bing (as of 12/30): 1,195 pages in its index, 13,560 impressions and 189 clicks in 28 days. PostHog visitors 12/31: 118 (ChatGPT 25, Bing and partners 19, Google 5).
Daily visitors added up, 12/25 to 12/31 vs 12/18 to 12/24: 1,093 vs 832 (+31%). ChatGPT 309 vs 205 (+51%), **but it has dropped four days in a row: 55, 51, 46, 38, 25.** It may be the holiday or the storm passing. Look again Monday.

**1/2 update (growth lead):** No change in clicks. GSC (loop.json `focus_clicks.all`, through 1/1): last 7 days 1 click and 88 impressions vs 0 and 98, position 23.3. Next read Tue 1/5; page detail is in the RECOVERY block. Bing (as of 12/31): 1,207 pages in its
index, 14,294 impressions and 198 clicks in 28 days. PostHog visitors 1/1: 173 (ChatGPT 42, Bing and partners 17, Google 0). Daily visitors added up, 12/26 to 1/1 vs 12/19 to 12/25: 1,113 vs 878 (+27%). ChatGPT 298 vs 239 (+25%), and its four-day drop
ended: 25 on 12/31, 42 on 1/1.

## Carried into week 2 (12/15 to 12/21), in order, after #0
1. **Powder calendar signup box high on the top ChatGPT landing pages.** The calendar box brought 6 of the last 10
   signups (PostHog). Pages, by ChatGPT visits in 28 days: /where-is-it-snowing (32),
   /things-to-do-in-park-city-in-winter (27), /things-to-do-in-breckenridge-in-winter (22),
   /guides/colorado-ski-resorts-for-families (20), /resorts/lake-louise (19), /resorts/cataloochee (18),
   /things-to-do-in-lake-tahoe-in-winter (16). Put `shared/calendar_cta` right after the short answer when the only box
   is lower down. Check `guard` first; approval pages go out as proposals.
   **12/17 re-rank (loop.json `ai.top_pages_28d`):** /wrightwood-snow-forecast 45 (now #1), /where-is-it-snowing 36
   (box added 12/16), /things-to-do-in-park-city-in-winter 28 (box added 12/9), /resorts/beech-mountain 22,
   /things-to-do-in-lake-tahoe-in-winter 20, /lake-tahoe-snow-forecast 19, /resorts/snowshoe 19,
   /guides/gifts-for-skiers 18, /resorts/cataloochee 18. Do /wrightwood-snow-forecast, /resorts/beech-mountain,
   /lake-tahoe-snow-forecast and /resorts/snowshoe first if the box is not in the first third.
   **12/21 re-rank (loop.json `ai.top_pages_28d`):** /wrightwood-snow-forecast 45, /where-is-it-snowing 35,
   /resorts/beech-mountain 28, /lake-tahoe-snow-forecast 25, /things-to-do-in-park-city-in-winter 23, /resorts/snowshoe 22,
   /resorts/blue-mountain-ontario 21 (new, and it brought a signup last week), /things-to-do-in-breckenridge-in-winter 19,
   /snowmobile-rentals/winter-park 18, /donner-pass-snow-forecast 18. Same order of work: Wrightwood, Beech, Lake Tahoe,
   Snowshoe, then Blue Mountain.
   **12/24 re-rank by RECENT ChatGPT visitors (PostHog, 12/16 to 12/23). Use this one:** the 28-day list in loop.json still
   shows Wrightwood and Park City on top, but both are noindex and get 0 now. /big-bear-snow-forecast 16,
   /donner-pass-snow-forecast 13, /lake-tahoe-snow-forecast 9, /resorts/snowshoe 8, /resorts/beech-mountain 6,
   /snoqualmie-pass-snow-forecast 6, /resorts/stowe 6, /resorts/sugar-mountain 5, /resorts/taos-ski-valley 5,
   /i-90-road-conditions 5, /i-80-road-conditions 4. Tahoe and Donner first: the storm peaks Sat 12/26 and Wed 12/30.
   **12/28 re-rank by ChatGPT visitors, last 7 days (PostHog). Use this one:** /donner-pass-snow-forecast 25,
   /big-bear-snow-forecast 25, /resorts/beech-mountain 17, /resorts/snowshoe 8, /resorts/mountain-high 8,
   /snoqualmie-pass-snow-forecast 8, /resorts/sugar-mountain 7, /lake-tahoe-snow-forecast 5. Donner and Big Bear already have the
   calendar box right after the short answer, and brought 0 signups from about 58 visitors. **Do next, one test:** on the pass and
   town forecast pages, offer a storm alert for that place ("Email me when Donner Pass gets a big storm") instead of the PDF
   calendar, if the alert form can take a pass. 4 of the 5 signups since 12/19 came from resort pages, which offer that
   alert. Check `guard` first. Judge 14 days after on signups per 100 visitors.
   **12/29:** the storm alert test is live on the pass and town forecast pages (0e0566a, 12/28). Judge it 1/11. Donner Pass had 11 visitors
   on 12/28, 10 of them from ChatGPT. **State page storm box, moved 12/19:** /ski-resorts/* had 53 visitors and 0 signups in the 10 days
   after vs 62 and 0 in the 10 days before (PostHog). Too few to judge. Keep it, no more work there. The last 3 signups all came from resort
   pages: Sugarloaf, Mt. Spokane, Arizona Snowbowl.
   **12/30:** Donner Pass is the #1 page after home: 44 visitors in 7 days, 39 from ChatGPT, 0 signups. The alert test there is 2 days old, judge it 1/11.
   **12/31:** first signup from /donner-pass-snow-forecast, 12/30 4:45 PM MT, two days after the storm alert went in. 53 visitors there in 7 days (47 from ChatGPT). One signup is
   not a result yet, still judge 1/11. **Top pages with 0 signups in 28 days (PostHog):** /epic-day-pass 48 visitors, /ikon-pass-resorts 41, /big-bear-snow-forecast 40,
   /when-do-ski-pass-prices-go-up 36. /powder-calendar got 8 signups from 22 visitors in the same time. See proposal 52 before changing them.
   **Winter town box, last check:** 45 visitors and 0 signups since 12/9, vs 34 and 0 in the 3 weeks before (PostHog). Keep it, stop checking.
   **Inline affiliate box (decided 12/30):** keep it for good. 17 clicks in 7 days vs 10, 40 in 28 days, more than any other box (loop.json).
   **1/1:** new signup from /resorts/badger-pass (12/31, 6:45 PM MT). 4 of the last 5 signups came from resort pages, the other from Donner Pass. **City hub box (added 12/25), first check:** 45 visitors and 0 signups in the 7 days
   after vs 14 and 0 in the 7 before (PostHog). Too few to judge. Keep it, look again 1/22.
   **1/2:** new signup from /resorts/beech-mountain (1/1, 12:30 PM MT). It had 36 visitors in 7 days, 35 from ChatGPT, and 13 of them on New Year's Day. Of the last 6 signups, 5 came from resort pages and 1 from Donner Pass.
2. **Signup box on the 5 pages with the most search clicks and zero signups:** /when-do-ski-pass-prices-go-up,
   /best-places-to-ski-in-december, /ikon-pass-resorts, /best-places-to-ski-in-february,
   /best-places-to-ski-in-january. Several are `blocked` (a change is being measured); do the ones that are not.
3. **AI citation gaps that match pages we already have:** "ikon vs epic pass which is better", "which ski resorts are
   on the epic pass", "mammoth mountain snow forecast", "park city snow forecast this week", "vail snow forecast".
4. **Index check done 12/14** (loop.json `initiatives`): drive routes 7 of 8 in search, 361 impressions, 1 click; snow map 1 of 1, 31 impressions, 0 clicks; snow timing studies 1 of 5, 66 impressions, 1 click, 1 signup. Little to gain on these until #0 is understood.

5. **Christmas pages, before the window closes (new 12/10).** Christmas searches peak now and end 12/25
   ("will it snow on christmas": 14,800 Google searches in Dec 2025, 720 in Jan; DataForSEO). Our Christmas pages get
   impressions and no signups: /best-ski-resorts-for-christmas (371 impressions, 0 signups), /christmas-in-lake-tahoe
   (position 6.6, 369 impressions, 0 signups), /guides/holiday-ski-trips (490 impressions). All `guard: auto`. Put
   `shared/calendar_cta` right after the short answer where it sits lower down. /white-christmas-odds is `blocked`;
   leave it.
6. **Android is live (12/9).** Checked 12/10: no page views say "coming soon" or iPhone only. Where a page shows
   only the App Store badge, add the Google Play badge next to it.

7. **Bing URL submit (fixed 12/14: `ok: true`, sent 45 at 5:30 MT).** Bing now has 773 pages indexed and 3,015 impressions in 28 days (was 404 on 12/8). History: loop.json `indexing.bing_submit` at 5:30 MT: HTTP 400, "exceeded your daily url
   submission quota: 100". Most likely the first batch sent when the job shipped on 12/10 used the day's quota (Bing's day may
   not match Denver's). If 12/12 fails too, check that only one job submits each day (config/recurring.yml, 5:30 MT).
   **12/12:** no error, but `sent: 0`, "Bing daily quota already used" at 5:30 MT, two days running. Something else is
   using the 100 a day, or Bing's quota day resets after 5:30 MT. Check config/recurring.yml for a second submitter and
   try moving the job later in the day.
   **12/17:** back to `sent: 0`, "Bing daily quota already used" at 5:30 MT (12/14 sent 45, 12/15 sent 97). Same
   pattern as 12/12. Look for a second submitter (IndexNow forecasts also ran 12/17) before moving the time.
   **12/21:** sent 0 again ("daily quota already used"), the 5th time in 8 days. Bing is now our main search source (see
   #0), so this matters more than it did. Find what uses the quota first (config/recurring.yml, any other job calling
   the Bing URL API). Proposal 32 (IndexNow for all changed pages) waits on Justin.
   **12/22:** sent 0 again ("daily quota already used", monthly 900 left). 6th time in 9 days. IndexNow forecasts did send today.
   **12/23:** sent 0 again ("daily quota already used"), but the monthly quota fell from 900 to 800 since yesterday. So
   about 100 URLs did go to Bing in the last day, just not from the 5:30 job's own count. Something sends first: find it.
   **12/24:** sent 0 again ("daily quota already used"), monthly quota 800 to 700. Same pattern: about 100 a day do go out
   before the 5:30 job. Bing's index grew to 1,054 pages, so this is a reporting puzzle more than a leak. Low priority.
   **12/31:** the monthly quota is now 0, so the URL submit has stopped until Bing gives us a new month. Check on 1/1 that it sends again. IndexNow forecasts did go out today.

   **1/1:** Bing gave us a new month (3,000 left), but the 5:30 job still sent 0, "daily quota already used". So the old puzzle is back: something else uses the day's 100 first, or Bing's day resets later. Move the job to
   the evening for a week and see. Bing is our main search source, so this is worth one small change.
   **1/2:** sent 0 again, same note. Monthly quota 3,000 to 2,900, so about 100 went out before the 5:30 job again. IndexNow forecasts did go out today.

8. **21 crews in one hour (new 12/12, check before anything else counts on it).** PostHog: 21 `crew_created` on
   12/11 between 3 and 4pm CT, all from `snowway-server`, platform Website, 21 different ids, almost no app or page
   activity around them. The week before had 0 to 4 a day. Look at those Crew rows (names, members, emails, IPs if
   logged). If they are a bot or a test, remove them and add a guard (rate limit or honeypot on crew create). Until
   then the growth lead reports reach with and without them (117 vs 96).

9. **Signup numbers disagree (12/13; looks cleared 12/14: loop.json `signups_last_week` now shows 4, none from Grand Targhee, matching the flat list. Still worth knowing what the 16 rows were).** loop.json `signups_last_week` says 25 signups, 16 of them
   from /resorts/grand-targhee with platform `unknown`. But `audience.email_reachable` stayed at 39 to 40 all week, and
   PostHog has 1 `email_signup` since 12/10. Find out what those 16 rows are (bot, test, unconfirmed, or a counting
   bug) before anyone builds on the Grand Targhee number. If it's a bot, same guard as #8.

10. **PNW storm this week (new 12/13).** /where-is-it-snowing at 12:04am MT 12/13: Mt. Baker 44.8", Stevens Pass 43.5",
   Snoqualmie 40.1", Crystal 38.2" in the next 7 days. /pacific-northwest-snow-totals and the Stevens, Snoqualmie,
   Baker and Crystal resort pages will get the visits. Make sure each shows the storm alert or calendar signup box in
   the first third (most readers stop at 18% scroll). /pacific-northwest-snow-totals lists 9 resorts; Mt. Baker has no
   station there, so a reader looking for Baker finds nothing. Worth a line pointing to its forecast.
   **12/15:** round two is coming. /stevens-pass-snow-forecast shows 33.8" in the next 7 days, 13.0" on Saturday.
   **12/19:** storm still on. /where-is-it-snowing 12:04 AM MT: Timberline 39.1", Meadows 39.0", Skibowl 33.8", White Pass
   28.7" (14.0" in 48h), Crystal 27.8" (13.0" in 48h), Snoqualmie 23.8" (12.0" in 48h). Tahoe joins: Boreal and Sugar
   Bowl 19.7", Kirkwood 19.0", heaviest Sunday. Press pitches today point to /ski-resorts/washington and
   /ski-resorts/lake-tahoe, so check the signup box sits in the first third on both.
   **12/20:** the Sierra takes over for Christmas weekend. /where-is-it-snowing 12:03 AM MT: Meadows 40.7" and Timberline
   40.3" (23" in the last 48h), Sugar Bowl 37.6", Bear Valley 37.3" (18.3" on Sat 12/26), Boreal 35.7", Palisades 34.0".
   Press today points to /ski-resorts/lake-tahoe and /resorts/bear-valley. /ski-resorts/lake-tahoe has the storm alert
   box near the top (checked 12/20). On /resorts/bear-valley the first box after the answer is the Amazon gifts row;
   check a signup box also sits in the first third.
   **12/21:** the storm spreads. /where-is-it-snowing 12:05 AM MT: Mount Washington (BC) 42.2" leads North America,
   Sugar Bowl 35.5", Boreal 34.1", Mt. Baker 31.5", Palisades 30.8", Mt. Hood Meadows 30.4" (22" in the last 48h),
   Mt. Bachelor 30.2". Today's press points to /resorts/mount-washington-alpine-resort, /resorts/mt-bachelor,
   /resorts/bridger-bowl and /resorts/hoodoo; check the signup box sits in the first third on each.
   **12/22:** the Sierra leads. /where-is-it-snowing 12:05 AM MT: Mammoth 32.7" (#1 in North America), China Peak 30.7",
   Bear Valley 29.4", Alyeska 28.7", Dodge Ridge 28.4", Sierra-at-Tahoe 27.0" (16.0" in the last 48h), Palisades 24.8"
   (16.0" in 48h). Mount Washington fell to 22.7" (#13). Today's press points to /resorts/mammoth-mountain,
   /resorts/china-peak and /ski-resorts-near/sacramento. All three are `index, follow` and show the storm alert box
   near the top (checked 12/22).

   **12/23:** BC and Mt. Baker lead. /where-is-it-snowing 12:05 AM MT: Mount Washington (BC) 43.0", Mt. Baker 42.9" (15.7"
   today), Mount Seymour 36.4", Grouse 35.6", Cypress 33.3", Boreal and Sugar Bowl 26.9". Northern New England is next: Bretton
   Woods 21.5" (17.9" on Mon 12/28), Saddleback 20.0", Cannon 19.4", Jay Peak 17.8". Today's press points to
   /resorts/mt-baker and /new-england; both are open to Google (checked 12/23). /new-england calls the Mount Washington Valley's
   Cranmore 3.7" at mid-mountain and 1.6" at the summit, and Attitash 3.3" vs 9.1". Check whether that is the model or a
   wrong elevation, since New Hampshire reporters will look at it.
   **12/24:** Tahoe leads the continent. /where-is-it-snowing 12:02 AM MT: Boreal 60.5", Sugar Bowl 60.4", Palisades 50.6",
   Tahoe Donner 49.9", Mount Washington (BC) 46.5", Bear Valley 45.6", Mammoth 38.9". Boreal: 22.4" on Saturday, 25.0" on Wed
   12/30. In the East most of it is Mon 12/28: Bretton Woods 21.1", Catamount 18.8", Mohawk 18.7", Butternut 16.7". Today's
   press points to /ski-resorts/lake-tahoe, /ski-resorts-near/albany and /resorts/china-peak, all open to Google (checked
   12/24). Two fixes: (a) /ski-resorts-near/albany and /ski-resorts-near/sacramento say "As of December 13, 2026, these
   ski resorts are open". That is 11 days old. Recheck and update, Berkshire opening dates too. (b) /new-england shows
   Vermont, New Hampshire and Maine only, so Berkshires and Connecticut readers have no table there.
   **1/2:** the storm moves to Washington. 12:05 AM MT, 7 days: Mt. Baker 56.2" (16.4" on Thu 1/7), Mount Washington (BC) 50.9", Crystal 45.1" (12.2" on Tue 1/5), Sugar Bowl 42.7", Boreal 42.1", Stevens Pass 31.5". Tahoe gets one more big day Sunday.
   Measured at stations by 4 AM MT, 48 hours: Palisades 31", Lee Canyon 22" (15" in 24h, the most in the West), Homewood 21", Boreal and Sugar Bowl 17", Kirkwood 16", Deer Valley and Park City 14". Press today points to /ski-resorts/washington, /resorts/mt-baker and /snow-totals.
   **1/1:** next storms, 12:06 AM MT, 7 days: Sugar Bowl 57.7", Boreal 54.6", Mt. Baker 53.8" (20.5" on Wed 1/6), Bear Valley 52.1", Soldier Mountain 44.4", Sun Valley 39.6". See the weather service table in URGENT before leading with any of these.
   Measured at stations by 4 AM MT, 24 hours: Palisades 27", Homewood 18", Boreal, Sugar Bowl, Deer Valley and Park City 15", Alta and Snowbird 14". Lee Canyon's station shows 7" in 48 hours. Press today points to /utah-snow-totals.
   **12/31:** the Sierra forecast has come down as the snow fell. 12:06 AM MT, 7 days: Mammoth 46.1", China Peak 42.4", Bear Valley 37.1", Sugar Bowl 35.2", Palisades 31.9". Mountain High (54.1")
   is not reliable, see URGENT. Measured at stations by 4 AM MT, 48 hours: Mt. Rose 31", Heavenly 24", Kirkwood and Homewood 23", Boreal and Sugar Bowl 22", Palisades 13". **Next storms:** Lee Canyon
   48.4" through Saturday, then Crystal 33.7" and Mt. Baker 31.8" (Crystal's biggest day is Tue 1/5). /ski-resorts-near/las-vegas still says "As of December 13, 2026, 8 ski resorts" are open. Recheck it today.
   **12/30:** see URGENT at the top. 12:04 AM MT, 7 days: Kirkwood 71.8", China Peak 70.2", Mammoth 69.4", Bear Valley 68.3", Sierra-at-Tahoe 66.2".
   Measured in 24 hours (stations, 4 AM MT): Boreal and Sugar Bowl 18", Mt. Rose 17", Homewood 14", Kirkwood 11". Palisades shows only 2" at its station
   while OnTheSnow lists 21" in 3 days for the resort. Check that station before the storm scorecard (#44) uses it.
   **12/29:** the peak moved back to **Wed 12/30** at Bear Valley, Mammoth and Mt. Rose. 12:05 AM MT, 7 days: Bear Valley 89.6", Sugar Bowl
   87.1", Boreal 84.7", Palisades 84.2", Kirkwood 80.8", Mammoth 80.7", China Peak 76.7" (biggest day Sat 1/2, 17.2"). Virginia got a
   surprise: Wintergreen reported 14" in 24 hours (https://www.onthesnow.com/virginia/wintergreen-resort/skireport, 12/28). Two to do:
   (a) /ski-resorts-near/los-angeles still says "As of December 13, 2026" for what is open. Recheck it, rain and snow reach LA Wednesday.
   (b) /ski-resorts-near-richmond has no open status and no measured snow. Add Wintergreen's and Massanutten's status with a source.
   **12/28:** New Year's Eve is now the biggest day across most of the Sierra. 12:06 AM MT, 7 days: Bear Valley 100.3", Mammoth 99.9",
   Sugar Bowl 95.3", Boreal 93.4", Kirkwood 88.3", Palisades 88.1", Dodge Ridge 84.3", China Peak 74.7" (biggest day Fri 1/1, 25.5").
   Other forecasts run lower: OnTheSnow's 12/27 range was 45 to 83" at Palisades and 56 to 78" at Kirkwood
   (https://www.onthesnow.com/news/snow-before-you-go/). /ski-resorts-near/new-york-city was rechecked 12/27 (16 open). Done.
   **After the storm (by Sat 1/2):** recheck closures and road status lines on the Sierra pages.
   **12/27:** the peak moved. 12:00 AM MT, 7 days: Bear Valley 110.8" (81.3" on Saturday), Mammoth 93.1", Dodge Ridge 92.2",
   Kirkwood 86.3", China Peak 85.6" (60.5"), Boreal and Sugar Bowl 78.5" (91.5" at Boreal), Palisades 77.0". The biggest day is
   now Thu 12/31 at Bear Valley, Dodge Ridge, Mammoth, June and China Peak, and still Wed 12/30 at Kirkwood and north. Measured
   in 48 hours: Mt. Rose 24.0", Boreal and Sugar Bowl 20.0", Kirkwood 17.0". Monday 12/28 in the East: Killington 16.3", Hunter
   15.3", Windham 14.3". **Do today:** /ski-resorts-near/new-york-city still says "As of December 13, 2026, 10 ski resorts" are
   open. Recheck it before the Catskills storm. The travel safety line from 12/25 (a) is live (56173d7). New press link:
   /new-england.
   **12/26:** the Sierra forecast came down a little in the north and went up in the south. 12:00 AM MT, 7 days: Boreal 91.5" (106.3"
   on Friday), Sugar Bowl 90.9", Bear Valley 81.3", Palisades 80.5", Dodge Ridge 80.0", Kirkwood 79.0", Mammoth 71.1", China Peak
   60.5" (47.9"). Biggest day everywhere: Wed 12/30 (Boreal 37.2"). Keep these pages' open status and road safety lines right
   through 1/1. Today's press links: /ski-resorts/lake-tahoe, /resorts/bear-valley, /resorts/mammoth-mountain,
   /resorts/china-peak, /ski-resorts-near/sacramento, /ski-resorts-near/albany.
   **12/25:** the Sierra forecast nearly doubled. 6:00 AM MT: Boreal and Sugar Bowl 106.3", Palisades 97.9", Kirkwood 82.4", Bear
   Valley 78.5", Northstar 72.7", Dodge Ridge 69.6", Mammoth 63.3", Mt. Rose 60.6", China Peak 47.9". Wed 12/30 is the big day
   everywhere (41.9" at Boreal), Sat 12/26 is next (25.3"). The National Weather Service also expects more than 10 feet on the
   crest by New Year's Day (https://www.sfchronicle.com/weather/article/tahoe-snow-storms-22596751.php). Two things to do:
   (a) **Add a travel safety line to the big storm box on Sierra pages, before Tuesday.** The box says "Rooms for Dec 29 to Jan 1
   go fast on powder weeks. Find a room", for the same days the weather service warns about people being stuck on roads and
   gives a 50% chance of "extreme" impacts on I-80 and Highway 50 on New Year's Eve (same story). Add one line above the
   room link: check the NWS warning and Caltrans before you drive, with links to weather.gov/rev and
   quickmap.dot.ca.gov (open both first). It is useful to readers and keeps us honest. Check `guard` on each page.
   (b) /ski-resorts-near/new-york-city still says "As of December 13, 2026, 10 ski resorts are open". Recheck it like Albany
   (12/24) and Sacramento (12/25). Hunter (17.8") and Windham (16.9") have a big Monday 12/28.
   New England's Monday storm shrank: Bretton Woods 14.2" for the week (21.1" yesterday), Catamount 2.5" (18.8").

11. **Black Ops Valdez new prices (new 12/15, small, do today).** The operator emailed 12/14 asking us to update
   /snowmobile-rentals/valdez. Their own site shows the same prices (checked 12/15):
   https://blackopsvaldez.com/sled-tours : full day tour $495 (4 to 5 hours, includes machine, minimum 2 people), half
   day $395 (2 to 3 hours, minimum 2), additional passenger $295 full / $195 half, guide for full day on your own sled
   $395, half day $295. https://blackopsvaldez.com/snowcat-and-sled-skiing : $495 per person, private snowcat $4,950 up
   to 10 people. These replace $395/$295/$195 tours and the $350 cat day. Cite both pages. Check whether the Valdez
   page or the /snowmobile-rentals hub shows a price range ("full-day rentals run $165 to $500") that needs a recheck.
   Tell the growth lead when it's live so Justin can send Josh an "it's live" note.
   **Done 12/15** (e457879), checked live 12/16. "It's live" note drafted for Josh 12/16.

12. **Check Mt. Hood Meadows' opening line (new 12/17, small).** /resorts/mt-hood-meadows says "opening is delayed, and
   no new date has been announced". A press search on 12/17 found outlets reporting Meadows opened 12/12 (not
   confirmed on skihood.com by the growth lead). Meadows is #2 of 330 this week, so the page is getting storm visits.
   Check skihood.com and fix the status with a cited source if it's stale. Same check for /resorts/eaglecrest.
   **12/18:** two more outlets confirm it: Sandy Post, 12/15 (https://sandypost.com/2026/12/15/mt-hood-meadows-timberline-lodge-open-for-2026-27-ski-season/,
   Meadows and Timberline opened Sat 12/12) and KATU. /resorts/mt-hood-meadows and /ski-resorts/oregon ("First to open: Mt. Hood
   Meadows delayed (no new date)") still say delayed, and Meadows is #2 of 330 with 59" coming, so it's the page storm
   readers land on. Confirm on skihood.com and fix today. Also /resorts/mt-spokane says "opening delayed"; check it.

13. **App and crew numbers to check (new 12/23, small).** (a) `audience.app_store_data_through` has said 12/17 for 4 runs in a
   row. See if the App Store import is failing or Apple is late. (b) 7 `crew_joined` events on 12/22, each the only join in a
   brand new crew (ids 64 to 71), 3 of them around the 12/22 Android build. If any are our own tests, remove them so the goal
   number stays honest.
    **12/24:** (a) moved: App Store data now runs through 12/19. (b) One more on 12/23 (crew 72). The running list (0k) says trips
    make a one-person crew, so these may be people starting trips. Confirm, and if so stop counting a crew of one as reach.
    **12/29:** `audience.app_first_downloads` fell from 42 to 39 while the App Store data date stayed at 12/23. Find out why (Apple restating
    a day, or the import double counting) and which number is right.

Done since 12/8: winter town pages got the calendar box after the short answer (12/9, measure 12/16).
**Measured 12/16:** /things-to-do-in-*-in-winter pages, 7 days before vs after (PostHog): 19 vs 23 pageviews, 0 vs 0
signups. Too few visits to judge. Keep the box; no more work on these pages until traffic comes back.

## Not this week
New page types with no signup path. Gear pages. Anything that needs a new data source.
