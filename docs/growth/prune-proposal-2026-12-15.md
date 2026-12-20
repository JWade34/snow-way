# Prune, 12/15 (Justin OK 12/15; items 1 to 5 live)

## What happened
Google clicks by day (Search Console): 12/6 76, 12/9 48, 12/11 30, 12/12 7, 12/13 1. Impressions 14,244 on 12/6,
7,894 on 12/11, 2,266 on 12/12. PostHog: 0 Google visitors 12/14.

Ruled out 12/15: Manual actions "No issues detected", Security issues "No issues detected" (Search Console, checked by
Claude). robots.txt, 200s, `index, follow` and self canonicals fine on home, /ski-resorts/colorado, /resorts/park-city,
/resorts/park-city/weather with a Googlebot UA. Not deindexed (site: search still lists pages; 1,426 indexed as of 12/10).

Every page group fell about 90% at once (12/12-14 vs 12/5-7 impressions): guides 12,121 to 803, single pages 8,942 to
549, best-time 5,869 to 296, resort pages 2,444 to 205, weather 1,438 to 24, compare 658 to 35. Hand-written guides fell
as much as templates, so this is a site-level judgment, not one bad template.

Best fit: Google's broad spam update ran 12/8 to 12/9 (Search Status Dashboard). Scaled content is one of its targets.
In the 8 days before the cliff we added or rewrote about 500 template pages: 45 pass pages (12/7), winter town pages
(12/10-11), 330 weather pages rebuilt and 20 city snow pages (12/11), snow totals pages (12/12), 6 near-me cities
(12/13). Not proven, but nothing else fits. The December core update has not started (as of 12/14).

## Pages that earn nothing (Search Console, 28 days before the drop, 11/14 to 12/11)

| Group | Pages | Clicks in 28 days | Notes |
|---|---|---|---|
| /resorts/*/weather | 365 | 4 | 159 of the 169 that showed up at all got under 50 impressions. Best: Park City 92 impressions, 0 clicks |
| /resorts/*/trail-map and /webcams | about 160 (not in the sitemap, but indexable) | 6 | 128 of 131 under 50 impressions |
| /<place>-snow-forecast (passes, towns, cities) | 64 | 0 | None made Search Console's top 1,000 pages. Pass pages live since 12/7, cities since 12/11 |
| /things-to-do-in-*-in-winter | 25 | 1 | Vail 184 impressions, Jackson Hole 79; the rest near zero |

That is about 600 of our 1,832 sitemap pages (plus 160 outside it) with almost no Google value.

## Keep (they earn)
Guides (295 clicks), single pages (354), best-time-to-ski (318), resort pages (125), getting-there (64), compare (51),
near-me hubs (38), region pages, lift tickets, where-to-stay.

## Proposal
1. Noindex (meta robots `noindex, follow`) and drop from the sitemap: /resorts/*/weather, /resorts/*/trail-map,
   /resorts/*/webcams. Pages stay up for visitors, app links and internal links. The weather table, trail map and
   webcams already sit on or link from the resort page, which keeps the value in one strong page.
2. /<place>-snow-forecast pages: keep the 10 with real demand and an outreach tie (Stevens, Snoqualmie, Donner,
   Berthoud, Thompson, Rogers and Blewett pass pages, which our widget pitches link to; Big Bear, Lake Tahoe, Truckee).
   Noindex the other 54 and drop them from the sitemap. Bing and ChatGPT can still read them.
3. Things-to-do: keep Vail and Jackson Hole, noindex the rest until they show demand.
4. Sitemap lastmod: today every URL says today's date every day. Use the real last change date. Google ignores a
   lastmod it can't trust.
5. No new template pages until Google recovers (rule added to focus.md 12/15). Daily runs improve existing pages.
6. Measure: Search Console daily clicks and branded "snowway" searches each Monday. Recovery from a spam update can
   take weeks to months after the fix; the next core update is due this month.

Undo: each item is one switch in code. Nothing is deleted.

## 12/18 update (Justin OK 12/18, commit e97e623)
GSC 12/18: 14 impressions in 24 hours (was ~14,000/day on 12/6). Still indexed (site: works) but we don't rank even
for "snowway". Technical checks clean again. PostHog last 7 days vs Dec 1-7 pageviews: Google 29 vs 611, ChatGPT
362 vs 279 (now #1, citations not the ad), Bing 64 vs 8, Yahoo+DDG 25 vs 3.

Text shared between sibling pages (3 samples, main content, name swapped): guides 6%, directory pages 12-26%
(snowmobile towns, near-city, bike parks, getting-there, compare), resort pages 42-52%, best-time 40%, where-to-stay
43-67%, lift tickets 55-65%. Directory pages kept as they are. Fixed the four resort templates: generic tips and FAQ
answers replaced with resort-only data (lift ticket rank, state table, $/1,000 ft, pass break-even day; powder odds
vs state), hidden notification states and the airport list moved into a <template>. Best-time pages stay in search
only with measured station odds or a search/AI visit since 11/1 (db/best_time_search_pages.yml): 149 kept, 216
noindexed. Sitemap resubmits itself daily (SitemapSubmitJob) and IndexNow runs on deploy.

## 12/20 update (Justin OK 12/20: "lets do all those steps")
Search Console still near zero: 16 to 112 impressions a day 12/14 to 12/18, 0 clicks. Manual actions and Security
issues: "No issues detected" again (Justin, 12/20). URL Inspection on 39 pages (top 25 by clicks 11/15 to 12/9 plus a
sample of every group): 4 indexed (home, /resorts/brighton, /getting-there/denver-to-breckenridge, /guides/trip-planning),
31 "Crawled - currently not indexed" across every group (ski size chart, best-places months, guides, compare, resorts),
3 never seen. Site-level, as above.

Pages that earned nothing in the 28 days before the drop (11/14 to 12/11), now out of search:
| Group | Pages | Impressions | Clicks | Change |
|---|---|---|---|---|
| /bike-parks/<park>, /bike-parks-in-<state>, /bike-parks-near-me | 72 + state + near-me | 230 | 0 | noindex, out of the sitemap until the spring bike push; /bike-parks hub stays |
| /snowmobile-rentals/<town> | 36 | 0 | 0 | noindex, out of the sitemap; /snowmobile-rentals hub (815 impressions, 6 clicks) stays |

Kept, they earn: /ski-resorts-near/* (38 clicks), /getting-there/* (64), /compare/* (51).
Pages stay live for people, the app, operators and links. Undo: SitePages.bike_park_paths / snowmobile_paths and the
robots line in each view. Removed from ~/.config/snowway/index-queue.txt.

Rules until Google recovers: no new pages of any kind (not just templates); daily runs improve the pages that earned
clicks before 12/12 (guides, single pages, best-time with data, resort pages, getting-there, compare, near-me).
Next read: Mon 1/18 (Search Console daily clicks, branded "snowway", URL Inspection on the same 39 pages). The December
core update had not started as of 12/20.
