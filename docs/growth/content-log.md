# Content log

One line per page or section shipped by the daily content routine (or by hand). The routine reads this first so it
never repeats a topic, and the weekly loop uses it to judge what worked (admin/ai shows citation wins per page,
Search Console shows clicks per page).

| Date | URL | Target query or AI question | Evidence it's wanted | Sources used | Linked from |
|---|---|---|---|---|---|
| 2026-12-03 | /when-does-it-snow-in-lake-tahoe | when does it snow in lake tahoe | Data-study backlog #1: 880 US searches a month, 1,600 in Dec, 2,400 in Oct, KD 7 (DataForSEO, 2026-11-29). No page answered it. | USDA NRCS SNOTEL daily data for 8 Tahoe ski-area stations, fetched 2026-12-03 (wcc.sc.egov.usda.gov), plus existing db/station_odds.yml | /ski-resorts/lake-tahoe, /christmas-in-lake-tahoe, /resorts/<9 Tahoe resorts>/best-time-to-ski (also sitemap, llms.txt, /guides, /powder-day-odds auto) |
| 2026-12-04 | /when-does-it-snow-in-utah | when does it snow in utah | Data-study backlog #2: 320 US searches a month, 720 in Oct/Nov, KD 22 (DataForSEO, 2026-11-29). No page answered it. /ski-resorts/utah shows 760 impressions at position 26 (loop.json, data through 2026-12-03). | USDA NRCS SNOTEL data already in db/station_monthly_snow.yml and db/station_odds.yml (6 stations, 9 Utah resorts, 2015-16 to 2024-25) | /ski-resorts/utah, /best-time-to-ski-in-utah (twice), /powder-day-odds list, /guides, /about (also sitemap, llms.txt auto) |
| 2026-12-05 | /when-does-it-snow-in-washington | when does it snow in washington | Data-study backlog #3: 170 US searches a month (DataForSEO, 2026-11-29). No page answered it. Also added a "How <area> compares" table to all four when-does-it-snow pages, and a May-is-rare FAQ answer when May snow days are under 5%. | USDA NRCS SNOTEL daily data for 6 Washington ski-area stations, fetched 2026-12-05 (wcc.sc.egov.usda.gov awdbRestApi), into db/station_monthly_snow.yml; existing db/station_odds.yml | /ski-resorts/washington, /best-time-to-ski-in-washington (twice), other /when-does-it-snow-in-* pages (compare table), /powder-day-odds list, /guides, /about (also sitemap, llms.txt auto) |
