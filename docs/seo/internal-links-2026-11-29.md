# Internal links audit (2026-11-29)

Goal: help Google index the ~270 sitemap pages it hasn't indexed yet by giving weakly linked pages more internal links.

## How this was measured
- **Links:** crawled all 1,009 sitemap pages on a local server. Counted, for each page, how many *other* pages link to it in the page body. The sitewide header and footer were left out because every page has them; breadcrumbs and "related" blocks count. Script: a one-off crawler (not kept in the repo).
- **Google status:** Search Console URL Inspection API, read-only, on 457 URLs: every non-resort page, plus a random 30 each of resort pages, best-time-to-ski pages and weather pages.
  - Result: 356 indexed, 71 "Discovered, not indexed", 29 "unknown to Google", 1 "Crawled, not indexed" (/weather).

## What Google hasn't indexed, by group
| Page group | Pages | Avg inbound before | Avg inbound after | Inspected | Indexed |
|---|---:|---:|---:|---:|---:|
| /powder-report/* (archive) | 1 | 1.0 | 1.0 | 1 | 0 |
| resort /weather | 214 | 1.0 | 4.5 | 30 | 2 |
| /christmas-in-* | 5 | 5.0 | 6.4 | 5 | 5 |
| /compare/* | 28 | 5.4 | 8.9 | 28 | 24 |
| /getting-there/* | 22 | 8.2 | 9.6 | 22 | 22 |
| resort /best-time-to-ski | 214 | 12.6 | 12.6 | 30 | 20 |
| /things-to-do-in-* | 10 | 15.6 | 15.6 | 10 | 10 |
| /ski-resorts/* (states, countries) | 50 | 17.7 | 17.7 | 50 | 38 |
| /guides/* | 84 | 18.6 | 18.9 | 84 | 74 |
| /ski-resorts-near/* | 29 | 20.0 | 20.0 | 29 | 19 |
| resort page | 214 | 20.2 | 20.2 | 30 | 26 |
| resort /lift-tickets | 19 | 21.8 | 21.8 | 19 | 19 |
| /best-time-to-ski-in-* | 9 | 22.9 | 23.9 | 9 | 1 |
| resort /where-to-stay | 50 | 53.9 | 53.9 | 50 | 46 |

**Findings**
- **Resort weather pages are the big hole.**
  - Only 2 of the 30 sampled are indexed, so roughly 200 of 214 are probably not.
  - Each one had a single body link, from its own resort page.
  - The /weather hub, linked in the footer of every page, showed 10 resorts and linked none of the weather pages. Google rated it "Crawled, not indexed", likely because it is thin.
- **The 9 state best-time pages are new (11/25) and already well linked.** Only 1 is indexed. They need GSC requests more than links.
- **Guides:** the average was fine, but the guides that come late in each topic got only 3 or 4 links. "Related guides" always showed the first 8 guides of the topic, so later guides never appeared.
- **Comparisons and drive routes:** few links (avg 5 and 8). Most are indexed anyway, but the 4 comparisons that aren't had the fewest links.

## What changed
1. **/weather hub** (`app/views/weather/index.html.erb`): new "7-day weather at every resort" A to Z index, grouped by state or country, linking all 214 weather pages. This also makes the page itself less thin.
2. **State and country pages** (`app/views/regions/show.html.erb`):
   - The 7-day snow number in the resort table now links to that resort's weather page.
   - New compact "Compare / Getting there / Christmas trips" lines list the comparisons, drive routes and Christmas town pages for that region's resorts.
3. **Resort best-time pages** (`app/views/resorts/best_time.html.erb`): the bottom line now links the resort's 7-day weather and lists its head-to-head comparisons.
4. **Related guides** (`Guide#related`): shows each guide's nearest neighbors in its topic, wrapping around the end of the list, instead of the topic's first 8. The weakest guides went from 3 to 4 inbound links to 9 to 12. Examples:
   - all-inclusive ski resorts: 4 to 12
   - best time to book a ski trip: 4 to 12
   - best women's ski jacket: 3 to 9
   - Every guide in a topic is now linked from another guide in that topic (tested).
5. **Guides hub** (`app/views/guides/index.html.erb`): new "Snow data and pass deadlines" list. It links:
   - powder day odds, snowiest resorts, the Powder Report, "when does it snow in" pages, the 9 state best-time pages
   - pass price dates, blackout dates, Epic Day Pass, opening dates, open now, and Christmas
6. **Home page** (`app/views/home/index.html.erb`): 5 more chips in the existing quick-links row: Powder Report, New England snow, when pass prices go up, pass blackout dates, when it snows in Colorado.

**Not changed:**
- Resort pages and comparison pages, because other work is editing them.
- The footer, which is already long.

## Weakest pages after the change (body links)
| Page | Before | After | Google status |
|---|---:|---:|---|
| /black-friday-ski-deals | 0 | 0 | indexed (seasonal, expires Dec 6) |
| /new-england | 1 | 2 | indexed |
| /powder-report/2026-11-05 | 1 | 1 | unknown to Google (weekly archive) |
| resort weather pages | 1 | 3 to 4, plus the /weather hub | about 7% indexed |
| /compare/* lowest | 3 | 6+ | 24 of 28 indexed |

## Next 60 URLs to request in Search Console (10 a day)
Requested 11/25 and 11/29 are left out. All of these were "Discovered, not indexed" or "unknown to Google" on 11/29, except item 1, which is new.

**Day 1**
1. https://snowway.app/when-does-it-snow-in-colorado
2. https://snowway.app/weather
3. https://snowway.app/best-time-to-ski-in-colorado
4. https://snowway.app/best-time-to-ski-in-utah
5. https://snowway.app/best-time-to-ski-in-california
6. https://snowway.app/best-time-to-ski-in-washington
7. https://snowway.app/best-time-to-ski-in-idaho
8. https://snowway.app/best-time-to-ski-in-montana
9. https://snowway.app/best-time-to-ski-in-oregon
10. https://snowway.app/best-time-to-ski-in-nevada

**Day 2**
11. https://snowway.app/ski-resorts/wyoming
12. https://snowway.app/ski-resorts/washington
13. https://snowway.app/ski-resorts/idaho
14. https://snowway.app/ski-resorts/new-hampshire
15. https://snowway.app/ski-resorts/pennsylvania
16. https://snowway.app/ski-resorts/alberta
17. https://snowway.app/ski-resorts/southern-california
18. https://snowway.app/best-ski-resorts-in-new-england
19. https://snowway.app/ski-resorts/massachusetts
20. https://snowway.app/ski-resorts/west-virginia

**Day 3**
21. https://snowway.app/ski-resorts-near/seattle
22. https://snowway.app/ski-resorts-near/los-angeles
23. https://snowway.app/ski-resorts-near/reno-lake-tahoe
24. https://snowway.app/ski-resorts-near/toronto
25. https://snowway.app/ski-resorts-near/vancouver
26. https://snowway.app/ski-resorts-near/montreal
27. https://snowway.app/ski-resorts-near/washington-dc
28. https://snowway.app/ski-resorts-near/bozeman
29. https://snowway.app/ski-resorts-near/albuquerque-santa-fe
30. https://snowway.app/ski-resorts-near/edmonton

**Day 4**
31. https://snowway.app/snowboard-size-chart
32. https://snowway.app/ski-boot-size-chart
33. https://snowway.app/ski-trip-planner
34. https://snowway.app/guides/winter-driving-to-ski-resorts
35. https://snowway.app/guides/how-to-ski-powder
36. https://snowway.app/guides/snowboard-jacket
37. https://snowway.app/guides/ski-rack-roof-box
38. https://snowway.app/guides/how-to-carve-on-a-snowboard
39. https://snowway.app/guides/goofy-vs-regular
40. https://snowway.app/guides/vermont-ski-resorts-for-families

**Day 5**
41. https://snowway.app/resorts/vail/weather
42. https://snowway.app/resorts/whistler-blackcomb/weather
43. https://snowway.app/resorts/keystone/weather
44. https://snowway.app/resorts/arapahoe-basin
45. https://snowway.app/resorts/jackson-hole/where-to-stay
46. https://snowway.app/resorts/big-sky/where-to-stay
47. https://snowway.app/resorts/crested-butte/where-to-stay
48. https://snowway.app/resorts/stowe/best-time-to-ski
49. https://snowway.app/compare/vail-vs-beaver-creek
50. https://snowway.app/compare/jackson-hole-vs-big-sky

**Day 6**
51. https://snowway.app/compare/keystone-vs-copper
52. https://snowway.app/compare/winter-park-vs-copper
53. https://snowway.app/guides/trip-planning
54. https://snowway.app/guides/snowboarding
55. https://snowway.app/guides/comparisons
56. https://snowway.app/resorts/snowshoe/where-to-stay
57. https://snowway.app/resorts/st-moritz
58. https://snowway.app/resorts/mt-norquay
59. https://snowway.app/ski-resorts/new-jersey
60. https://snowway.app/widget

The other resort weather pages are left to the new /weather hub and region links rather than spending requests on them. Re-run the inspection in 2 to 3 weeks to see whether the weather share improved.
