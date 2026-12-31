# Google recovery log (newest first)

## 2026-12-31 (first daily run; numbers from 11:46 AM MT)
- **Core pages:** 21 of 293 indexed. Google has re-read 55 since the cleanup: the homepage is indexed, the other 54 were refused.
  The other 20 indexed pages are copies from before the cleanup, so that number could still fall as Google re-reads them.
- **Hidden pages:** 115 of 736 still indexed. Google has re-read 5 and saw the noindex on all 5.
- **What changed:** nothing to compare yet. This is the first row in recovery-numbers.tsv.
- **What the refused pages share:** 23 of the 54 are resort "best time to ski" pages. The rest are a mix of resort, city, compare, lift ticket
  and forecast pages, so no page type is being accepted. With only the homepage accepted, there is no winning pattern to copy.
- **Never seen by Google:** 17 core pages. Five are the snow totals pages (/snow-totals, Colorado, Utah, Lake Tahoe, Pacific Northwest),
  which run on measured station data. Not checked: whether bin/index-daily has requested them (this run can't read its queue).
- **Clicks and impressions, all focus searches:** 1 click and 101 impressions in 7 days, against 0 and 106 the 7 days before. Flat.
- **Jobs:** the page check hit Google's rate limit after 973 pages, but every page on file has a check from today. The hidden-page list has no
  send recorded yet. The likely reason is that it shipped after this morning's 5:15 AM MT send. It is live. If it is still blank on 1/1, that is a fault.
- **Don't mix two counts:** Search Console's 663 indexed covers every address it knows. The 21 and 115 here cover only pages on our lists.
- **Advice, from John Mueller (Google):**
  - Bluesky, about 11/10: "Just making the site smaller doesn't significantly raise the overall quality of the site." He also said this status is
    usually "a sign that Google's quality systems are unconvinced about your site"
    (seroundtable.com/google-crawled-discovered-currently-not-indexed-42507.html). So cutting 293 pages to 100 is not a fix by itself.
  - Reddit, reported 12/30: moving domains carries "some amount of risk - temporarily at least", and don't do it "on a whim"
    (seroundtable.com/google-reverting-site-move-42862.html). That was about undoing a site move, not our case.
- **Updates:** no new one found running. Google's notice for the January 2027 core update says it covers how content is judged, "including
  freshness, especially when people ask longer, more complex questions". No start date
  (seroundtable.com/google-preannounces-january-2027-core-update-42786.html).
- **Recoveries:** Marie Haynes wrote up 4 sites that came back after the December 2025 core update. The sites are unnamed and Haynes says the cause isn't
  certain, so it isn't evidence for us.
- **Today's move:** queue #1, the forecast scorecard, assigned for Fri 1/1. The build notes now cover the traps in the station data.

## 2026-12-31 (day 1, by hand)
- **Numbers (Search Console):** 663 indexed, 875 crawled but not indexed, 36 noindexed. 39 rejected pages were re-read since 12/23.
- **Shipped:** the list of hidden pages for Google to re-read, a daily check of every page with Google, this daily run.
- **Advice found:** rewriting AI pages doesn't restore trust, and "public data plus an AI write-up" is Mueller's example of not useful.
  Queue changed to fewer pages and our own data first. No well-documented recovery from this kind of drop was found.
- **Next move:** queue #1, the forecast scorecard.
