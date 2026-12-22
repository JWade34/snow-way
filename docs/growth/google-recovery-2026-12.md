# Google recovery plan (started 2026-12-22)

## What happened
- Google impressions fell about 99.9% from 12/12. Last 7 days to 12/21: 168 impressions, 0 clicks (prior 7: 41,920 and 162).
- Two Google updates overlapped: the December core update (12/2 to 12/18) and a spam update (12/8 to 12/9).
  We shipped about 500 template pages 12/7 to 12/13. Source: seroundtable.com/google-december-2026-core-update-done-42784.html
- Not technical: Googlebot gets 200s, correct canonicals, index tags, open robots.txt (checked 12/22). Bing has 1,015 pages.
- No manual action, so there is nothing to appeal. Google's systems re-judge the site over months
  (developers.google.com/search/updates/spam-updates).
- Mueller (Sept 2026): after programmatic pages Google may have "lost faith" in a site; cleanup and showing value are
  separate steps and the second "tends to take time & significant effort". (Nov 2026): only a few pages indexed
  "sounds like a general quality issue".

## The moves
1. **Google sees only the core (done 12/22).** db/google_core_pages.yml: 293 of 1,047 pages, picked from 28-day data
   (3+ clicks or 200+ impressions, AI citations, 3+ AI visits) plus hubs, comparisons and press link targets.
   Every other page keeps `robots: index` but gets `<meta name="googlebot" content="noindex, follow">`.
   Nothing is deleted. Bing, ChatGPT, Perplexity and visitors still get every page.
   /sitemap.xml (Google, robots.txt) lists only the core. /sitemap-all.xml (Bing, sent daily by SitemapSubmitJob) lists all.
2. **Make the core clearly ours.** Our own data first on each core page: station snowfall, rankings, storm totals,
   snowpack, real photos, resort-specific notes. No new template pages until Google recovers.
   **Done 12/22:** bin/template-audit measures it (sentences only; over 30% shared with 3+ core pages reads as a
   template). 187 of 293 were over. Each now has its own researched, sourced write-up (db/page_notes/*.yml), repeated
   method notes and FAQs were cut, promo boxes are data-nosnippet. 48 left at 31 to 40% (mostly resort forecast data).
   Rule from now on: no core page ships without a PageNote, and re-run bin/template-audit after template changes.
   Justin's first-hand ride notes (admin, "Clean it up") are the strongest next step.
3. **Links and brand, as fast as possible.** Press pitches with our data (the Boston Globe already uses our table),
   data studies, App Store ratings, social profiles, Wikidata. Google needs to see SnowWay as a real brand: today a
   search for "snowway.app" shows nothing.
4. **Last resort, only if the January 2027 core update brings nothing:** a new domain with only the best pages and no
   redirects. Costs the brand, app links and 83 linking sites. No proven case found.

## How recovery works, and what to watch
- Google has to recrawl the core pages and see they changed. Request indexing in Search Console (about 10 a day) on
  the homepage and top core pages after each upgrade.
- Demotions from spam and quality systems usually lift slowly, over months, often around a core update. Google
  pre-announced a January 2027 core update (no date yet).
- Signs it's working, in order: a brand search shows the homepage again; `site:snowway.app` count grows; GSC
  indexed pages rise; impressions return on core pages; then clicks.
- Check every Monday: GSC Indexing > Pages (indexed count, top reasons), core-page impressions, brand search.
- Check-in dates: 2027-01-05 (2 weeks), after the January core update, 2027-03-22 (3 months).

## What we don't know
- No documented recovery from this kind of drop was found. The closest case (30,000 pages down to 5 indexed, same
  moves) had not reported a result. Treat everything here as a bet, and keep Bing and AI engines growing meanwhile.
