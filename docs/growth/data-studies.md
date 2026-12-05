# Weekly data study (Claude routine)

One new data-backed page a week. Each one answers a question people type into Google and ask AI assistants, using numbers only
Snow Way has (measured snow at USDA SNOTEL and NOAA stations, our forecasts, sourced resort facts). Original numbers are what
AI engines and journalists cite, so these pages are our best route to citations and links.

## 1. Pick the topic (about 15 minutes)
1. Pull candidates from three places:
   - `loop.json` `citation_gaps` (questions no AI engine cites us for) and `query_gaps` / `page_queries` (queries we get impressions for but rank past 10).
   - DataForSEO `dataforseo_labs_google_keyword_overview` on 15-30 question-style variants ("when does it snow in X",
     "snowiest month in X", "does it snow in X in April", "best month to ski X"). Keep US, English.
   - The backlog below.
2. Keep a topic only if all three hold:
   - **Volume:** 100+ US searches a month, or a peak month of 500+ that's coming up in the next 8 weeks.
   - **Easy:** competition LOW and keyword difficulty under 25 (or none listed).
   - **Ours:** our data answers it with a number nobody else publishes. If we would only be repeating other sites, skip it.
3. Check for cannibalization. If an existing page already targets the same intent (for example, `/best-time-to-ski-in-<state>` covers "best time to ski"),
   improve that page instead, or pick a different angle (how much snow falls vs. how often it snows).
4. Never invent a number. Every figure comes from data in the repo (db/*.yml, the database) or a fetched page that's cited on the page.

## 2. Page checklist
- **Answer first:** one or two sentences with the direct answer and the key number, in `.tldr`, generated from the data so it updates itself.
- **Key-numbers table:** a month or resort table with a caption, readable on a 390px phone (hide the less important columns below `sm`).
- **FAQ:** 4-5 questions phrased the way people search, answered from the same data. FAQPage markup through `faq_schema`.
- **Structured data:** Article (with `dateModified` and speakable), BreadcrumbList, FAQPage, and Dataset (source, temporal coverage, license).
- **Dated byline:** `shared/byline` with the data's `generated_on` date.
- **Email box** right after the short answer or the first table (`shared/inline_signup`).
- **Methods and sources** at the bottom: the station rule, the stations used, a link to the source agency.
- **Title** ≤70 chars ending in "| Snow Way"; **description** 50-160 chars with the answer in it.
- **Internal links** from 2-3 related pages (the state or region page, `/powder-day-odds`, `/best-time-to-ski-in-<state>`).
- **Discovery:** add the path to `SitePages` (sitemap) and a line to `app/views/llms/index.text.erb`.
- **Gate:** `UX_PORT=<free port> bin/ux-check --serve <paths>`, review the phone screenshots, then `bin/rails test` green.
- After deploy: request indexing in Search Console (part of the daily batch) and log the page in `db/seo_proposals.yml` as `kind: content`.

## Week 1 (2026-11-29): When does it snow in Colorado?
- Page: `/when-does-it-snow-in-colorado` (`SnowTiming`, `app/views/snow_timings/show.html.erb`).
- Target: "when does it snow in colorado", 1,300 US searches a month (2,400 in Oct and Nov), KD 4, competition LOW. Also
  "snowiest month in colorado" (390 a month, 1,000 in Jan and Feb), "does it snow in colorado in april" (140), "... in may" (70).
- New data: `db/station_monthly_snow.yml`, average new-snow water by month at each SNOTEL station (`bin/rails resorts:station_monthly_snow STATES=Colorado,Utah`),
  plus the existing `db/station_odds.yml` frequencies. Colorado result: March is the snowiest month (19% of the November-May new snow, new snow on 32% of days).
- Angle vs `/best-time-to-ski-in-colorado`: that page answers "which month has the best powder odds" for a ski trip. This one answers "when does it snow" and
  "how much", including May, and ranks resorts by measured snow amount.
- Adding a state: put it in `SnowTiming::PUBLISHED` after running the rake task for it and reading its page. Utah's data is already in the yml.

## Week 2 (2026-11-29): White Christmas odds at ski resorts
- Page: `/white-christmas-odds` (`WhiteChristmas`, `app/views/pages/white_christmas.html.erb`, `pages#white_christmas`).
- Target: "white christmas odds" and "chance of white christmas" (320 a month each, 2,900 in December, KD 20, competition LOW).
  Also "white christmas colorado" (260 in Dec), "white christmas utah" (140 in Dec), "will it snow on christmas in colorado/utah" (110/90 in Dec).
  Broad "will it snow on christmas" (14,800 in Dec, KD 23) is mostly about towns; the page answers it for the mountains.
- New data: `db/christmas_snow.yml` (`bin/rails resorts:christmas_snow`): snow depth on December 25 and new snow on December 24-25 at the
  59 resorts with approved SNOTEL stations, every Christmas 2010-2025. Result: 48 of 54 stations had snow on the ground every Christmas;
  24+ inches in 65% of years at the average station; Grand Targhee, Schweitzer, Crystal Mountain, White Pass and Stevens Pass had 24+ every year.
- Linked from `/best-ski-resorts-for-christmas` and the five `/christmas-in-*` pages. Not from `/powder-day-odds` (guard `blocked` on 11/29).
- Refresh each January: change `last` in the rake task to the new year, rerun, and the page updates itself.

 (US monthly search volume from DataForSEO, 2026-11-29)
| # | Study | Main keyword (volume, difficulty) | Data we have | Notes |
|---|-------|-----------------------------------|--------------|-------|
| 1 | ~~When does it snow at Lake Tahoe?~~ (shipped 2026-12-03, `/when-does-it-snow-in-lake-tahoe`) | when does it snow in lake tahoe (880; 2,400 in Oct; KD 7) | SNOTEL for Tahoe resorts | Tahoe spans California and Nevada: group by resort list, not state. Publish by early January (1,600 in Dec). |
| 2 | ~~When does it snow in Utah?~~ (shipped 2026-12-04, `/when-does-it-snow-in-utah`) | when does it snow in utah (320; 720 in Oct/Nov; KD 22) | Monthly water already fetched | Add "Utah" to `SnowTiming::PUBLISHED`, review the copy. |
| 3 | When does it snow in Oregon / ~~Washington~~? (Washington shipped 2026-12-05) | oregon (260), washington (170) | SNOTEL | Oregon has only 3 measured resorts (2 stations), under MIN_RESORTS 5: needs more stations or a Pacific Northwest group. |
| 4 | When does it snow in Montana / Idaho / Wyoming? | montana (210), idaho (70, KD 3), wyoming (90) | SNOTEL | Check each state has 5+ measured resorts; group the Northern Rockies if not. |
| 5 | ~~White Christmas odds at ski resorts~~ (shipped week 2) | white christmas odds (320; 2,900 in Dec; KD 20) | Needs daily SNOTEL snow depth on Dec 25 (new fetch) | Must ship by about Dec 10 to catch the December spike. |
| 6 | Ski resorts with the most snow (measured) | ski resorts with the most snow (260; 880 in Dec; KD 5), most snow ski resorts (260) | Season new-snow water per station + sourced averages | Improve `/snowiest-ski-resorts` with the measured ranking rather than a new page. |
| 7 | When does it snow in New Mexico / California? | new mexico (110), california (90) | SNOTEL (few resorts) | May need a region page instead of a state page. |
| 8 | When does it snow in Vermont? | when does it snow in vermont (110; 320 in Oct) | NOAA weather stations only | Different station network: label it clearly and never mix with SNOTEL. |
| 9 | Resort-level "when does it snow in Vail / Park City / Breckenridge" | vail (90), park city (70, KD 1), breckenridge (30) | Per-resort monthly water | Add the monthly water table to `/resorts/<slug>/best-time-to-ski` rather than new pages. |
