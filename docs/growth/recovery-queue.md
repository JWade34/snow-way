# Google recovery queue

Worked top to bottom by the daily run, one a day. Status: open, assigned (date), shipped (commit), proposal (branch), waiting on Justin.

| # | Move | How it ships | Status |
|---|---|---|---|
| 1 | **Forecast scorecard.** A page that shows what we forecast against what the snow stations measured, from ForecastSnapshot and SnowObservation (saved daily since 12/10): by resort, 1, 3 and 5 days ahead, including where we were wrong. Say how many days are behind each number; hide resorts with too few. No forecast site offers this from our data, and it is the best press pitch | Proposal branch with screenshots; Justin reviews before it goes live | assigned 12/31, to build Fri 1/1. Not built at 4:45 AM MT 1/1, before the content routine starts. Check the branch on 1/2 |
| 1b | **Older hidden pages.** Search Console counts 663 indexed pages, but only 136 of the 1,029 pages we check are indexed. Most of the rest are probably pages hidden 12/15 and 12/20 (weather, webcams, trail maps, bike parks, snowmobile towns), which are not in our check or on the removal list. site:snowway.app still shows some. Confirm, then add them to both | IndexStatusJob and /sitemap-removed.xml | waiting on Justin |
| 1c | **Page check retry, only if 1/2 fails too.** The 1/1 check got 0 pages: Google's rate limit stopped it on the first batch, and the job gives up for the day on that error. If the 1/2 run also checks 0, have it wait and try again later the same day | IndexStatusJob | watching, decide 1/2 |
| 2 | **Smaller core.** Rank the 293 core pages by: our own data on the page, first-hand notes, real clicks or AI visits, links from other sites. Propose about 100 to keep. List what would be hidden and the clicks each had. Mueller, 11/10: making a site smaller doesn't by itself raise its quality much (link in the 12/31 log), so for each page kept, name the one thing that makes it better | Doc: docs/growth/core-100-proposal.md | open |
| 3 | **Fewer paid links.** /resorts/mammoth-mountain has 24. Keep the few next to a sentence that recommends them. One page first, compare affiliate clicks, then the rest | Proposal branch with screenshots | open |
| 4 | **Links from core pages to hidden pages.** Core pages link to about 1,400 paths outside the core. Cut the long lists; keep links a reader needs | Template change, one template at a time | open |
| 5 | **Measured snow first.** On core resort pages with a snow station, lead with what fell and how our last forecast did, above any written summary. Pages with `guard: auto` only | One page type at a time | open |
| 6 | **Justin's notes** on 10 resorts Justin has ridden, published as Justin says them | Justin dictates, then publish | waiting on Justin |
