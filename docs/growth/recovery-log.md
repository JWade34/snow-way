# Google recovery log (newest first)

## 2027-01-02 (numbers read 4:45 AM MT; page checks from 3:30 to 3:49 AM MT today)
- **The page check works again:** 1,049 pages checked, no error. So 1/1 was a one-day limit, not a fault. Queue 1c is closed.
- **Core pages: 17 of 293 indexed, down from 21 on 12/31.** Re-read went from 55 to 59, refused from 54 to 58. The likely story is that
  4 old copies were re-read and dropped, as the 12/31 entry warned. We don't keep each day's page list, so the 4 can't be named.
  The homepage is still the only re-read page accepted. The other 16 indexed pages are copies from before the cleanup, so expect more drops.
- **What the refused pages share:** still no pattern to copy. 22 of the 58 are resort "best time to ski" pages; the rest are a mix of types.
  11 refused pages were last read on 1/1. Since only 4 pages are newly re-read, at least 7 of those 11 had been re-read before and were refused again.
- **Never seen by Google:** still 17 core pages, including all 5 snow totals pages. Those run on measured station data, so Google
  has not yet judged some of our most original pages. bin/index-daily orders its list by past clicks, which would put new pages near the end.
  This run can't read that list. New queue item 1d.
- **Hidden pages:** 119 of 756 still indexed. It was 115 of 736, but 20 more pages were checked this time, so this is not a clear rise. 5 re-read, no change.
- **Hidden-page list:** sent 1/1 at 5:15 AM MT with no error, so that worry is closed. The live file has 547 pages, matching our count.
  It has been out one day. Judge it around 1/8.
- **Clicks and impressions (through 12/31):** 1 click and 88 impressions in 7 days, against 0 and 120. Too small to read anything into.
- **Yesterday's move, the scorecard:** not confirmed built. /forecast-scorecard is a 404, which is right for a branch. There is no record
  of the branch in our docs or git history here, but this Mac only pulls main, so a pushed branch could be missed. Yesterday's page commit
  on main (b3951e5) fixed the resort closures, which the rules put first.
- **Advice, new:**
  - John Mueller (Google), Reddit r/SEO, reported 12/24, to the owner of a new 900-page affiliate site: if pages look like the output of a single AI prompt there is
    "little reason for them to be indexed". The writer's summary, not a quote: Mueller suggested a small set of tools people would share, and
    thinking of regular users before search (searchenginejournal.com/asked-about-backlinks-googles-mueller-points-to-page-value-tools/603001/).
    That supports the scorecard and the snow totals pages over more write-ups.
  - John Mueller, Bluesky, reported 12/31: "some pages go months between recrawls"
    (seroundtable.com/google-ai-content-removal-42875.html). So 5 hidden pages re-read in 11 days is slow, but not a sign of a fault.
- **Updates:** no sign that the January 2027 core update has started. The status page still shows only the 12/16 notice
  (status.search.google.com/products/rGHU1u87FJnkP6W2GwMi/history). No new documented recovery found.
- **Today's move:** queue #1 again, the forecast scorecard. The brief now says to look for yesterday's branch first and finish it if it exists.

## 2027-01-01 (numbers read 4:45 AM MT; all page checks are from 12/31)
- **No new page numbers today.** The 3:30 AM MT check got 0 pages: "Rate limit exceeded". The 1/1 row in recovery-numbers.tsv is a copy
  of 12/31, not a flat day. Latest known: 21 of 293 core pages indexed, 55 re-read, 1 of those accepted (the homepage), 54 refused.
  Hidden: 115 of 736 still indexed, 5 re-read.
- **Why it failed:** Google allows 2,000 checks a day per site (developers.google.com/webmaster-tools/limits). Likely cause, not confirmed: the
  12/31 checks used up the allowance. The job also skips pages checked in the last 20 hours, so it would have
  rechecked none of the pages on file this morning even without the limit. The 1/2 run should recheck them all. If it also gets 0, that is a real fault (queue 1c).
- **Hidden-page list:** still no send recorded, and that is not a fault yet. This corrects the 12/31 note: these numbers are read at 4:45 AM MT and the
  send runs at 5:15. /sitemap-removed.xml loads and is dated 12/22. If it is blank on 1/2, it is a fault.
- **Clicks and impressions:** data still runs through 12/30, so nothing new: 1 click and 101 impressions in 7 days, against 0 and 106.
- **Also seen:** linking sites fell from 83 (12/20) to 17 (12/27), while quality ones rose from 8 to 11. Cause not known. It could be spam links dropping
  out or a change in the data provider's count. Compare with the next Sunday check. Bing's direct page submission has no monthly allowance left and sent 0 on 12/31.
- **Scorecard:** not built yet. The content routine starts after this run, and /forecast-scorecard is a 404, as expected.
- **Advice, new:** John Mueller (Google), LinkedIn, 1/1, about someone else's article: "Don't be afraid to use AI, but don't position it as not using AI",
  and disclosing it "might make people feel less like they're getting taken for a ride"
  (seroundtable.com/google-john-mueller-new-years-day-42883.html). This is about readers' trust, not ranking. Our /about page already says AI helps
  draft many guides and resort write-ups, so no change needed.
- **Updates:** Google's status page lists the January 2027 core update as announced 12/16, with no sign that it has started. The December
  core and spam updates are finished (status.search.google.com/products/rGHU1u87FJnkP6W2GwMi/history). No new documented recovery found.
- **Today's move:** queue #1, the forecast scorecard, as a proposal branch. Added to the brief: lead with an all-resorts table, because many
  single resorts won't have 10 scored days yet; name Open-Meteo as the source; don't reuse PassSnowTally's day rule.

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
