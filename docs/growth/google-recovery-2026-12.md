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
   method notes and FAQs were cut, promo boxes are data-nosnippet. 0 of 293 over 30% by the end of 12/22.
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

# Plan from 12/31 (Justin: "I don't want to wait and hope")

## What Search Console shows (read 12/31)
- 663 pages indexed, 875 "Crawled - currently not indexed", 17 discovered. No manual action.
- **Google has mostly not seen the cleanup.** Only 36 pages are counted as noindex, though we hid 756 on 12/22. Of the
  875 rejected pages, 39 were crawled 12/23 or later. Of the 663 indexed, only the homepage was. Crawling is about 70
  requests a day, half of them HTML.
- **The rewrite alone has not won pages back.** Those 39 are mostly rewritten core pages, and Google still passed.
- bin/index-daily skipped pages that said "URL is on Google" even when Google's copy was from before 12/22. Fixed 12/31.
- Brand: "snowway" is corrected to "sno way" (a snowplow maker). For "snowway ski forecast" our site sits below
  justinmckelvey.com, the App Store and superdupr.com.

## What is still weak on the site
1. First-hand content: 1 of 31 core resort pages (Mammoth) has Justin's own notes. The rest are AI-researched summaries.
2. Paid links: 24 on /resorts/mammoth-mountain. Every one of the 293 core pages has at least one.
3. Core pages link to about 1,400 paths outside the core, many of them hidden from Google.
4. 293 pages is still a lot for a site Google doubts.

## Who we can reach at Google
| Route | What it does | Use it? |
|---|---|---|
| Search Console "Submit Feedback" (developers.google.com/search/docs/ranking/submit-feedback) | Official. Engineers review in aggregate. No manual change for one site | Yes |
| John Mueller on Bluesky | Google staff, public. Answered two sites like ours the week of 12/28 and offered to forward queries with poor results (seroundtable.com 42861, 42875) | Yes, best human route |
| Search Central Help Community | Volunteers. Blunt, specific, public | Yes |
| Indexing issue form (support.google.com/webmasters/contact/indexing_issue_form) | Bugs only, says it can't speed indexing and won't answer other issues | No, ours isn't a bug |
| Reconsideration request | Manual actions only | Not available |
| Office hours form | Google says not for one site's problem | No |

## The work
| When | What | Who |
|---|---|---|
| Now | Send the 3 messages below | J |
| Now | Separate sitemap of the 756 hidden pages, dated 12/22, sent to Google only, so it sees the noindex sooner. Google says a sitemap is the way to ask for many recrawls; it doesn't promise speed. Remove it once they drop out | C, needs J's OK |
| By 1/7 | Cut paid links on core pages to the few that help, starting with resort pages. Watch affiliate clicks | C, needs J's OK |
| By 1/7 | First-hand notes and photos on 10 resorts Justin has ridden | J dictates, C publishes |
| By 1/14 | One thing nobody else has: a forecast scorecard, what was forecast against what the snow stations measured, by resort. Also the best press pitch | C, needs J's OK |
| By 1/14 | Cut Google's list from 293 to about 100 pages: our own data, first-hand notes, or real demand | C proposes, J OKs |
| Every week | Press links to the scorecard and snow totals | J sends |

Checks: Mondays, plus one week after the January core update ends. Watch noindexed count (36 now), pages crawled since 12/23,
brand search, impressions. **Decide on 3/22:** if core pages are re-read and still rejected after the January update,
revisit a small new site. Google may act on new sites made to keep breaking the same policies, so only with a real rebuild.

## Text to send
**Search Console feedback** (hashtag: copy it from the update's final entry on status.search.google.com)
> snowway.app is a free ski snow-forecast site. Web impressions fell from about 10,000 a day in early December to near zero by Dec 13, across the whole site. No manual action. We published about 500 similar pages Dec 7 to 13, which was our mistake. On Dec 22 we cut the pages open to Google from 1,047 to 293 and rewrote the ones that read like templates. Pages crawled since then are still "Crawled - currently not indexed". Example query: "snowway" is corrected to "sno way", a snowplow maker, and our homepage doesn't lead for "snowway ski forecast".

**Bluesky, to John Mueller**
> Hi John. My ski forecast site snowway.app fell from ~10k impressions a day to near zero on Dec 12. My mistake: ~500 template pages in a week. On Dec 22 I noindexed ~750 pages and rewrote many of the rest. What still looks weak to you? I'd rather hear it straight.

**Help community:** use the 12/24 draft with today's numbers: 663 indexed, 875 crawled not indexed, 17 discovered. Add: "Pages Google re-crawled after the cleanup are still not indexed."
