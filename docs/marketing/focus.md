# Focus for the page routines (set by the growth lead)

The Monday loop, the daily content routine and the Thursday run read this first. Pick work from here before anything
else, as long as it passes the normal rules (guard, sources, UX gate, tests). Updated 2026-12-13 (daily).

## Why
Goal: 1,000 people we can reach by 12/31 (docs/marketing/goals.yml). We are at 121 (12/13; about 100 without the unverified 21-crew burst). Signups beat traffic right now:
a change that turns visitors into email signups or app installs is worth more than a new page this month.

## This week (12/8 to 12/14), in order
1. **Powder calendar signup box high on the top ChatGPT landing pages.** The calendar box brought 6 of the last 10
   signups (PostHog). Pages, by ChatGPT visits in 28 days: /where-is-it-snowing (32),
   /things-to-do-in-park-city-in-winter (27), /things-to-do-in-breckenridge-in-winter (22),
   /guides/colorado-ski-resorts-for-families (20), /resorts/lake-louise (19), /resorts/cataloochee (18),
   /things-to-do-in-lake-tahoe-in-winter (16). Put `shared/calendar_cta` right after the short answer when the only box
   is lower down. Check `guard` first; approval pages go out as proposals.
2. **Signup box on the 5 pages with the most search clicks and zero signups:** /when-do-ski-pass-prices-go-up,
   /best-places-to-ski-in-december, /ikon-pass-resorts, /best-places-to-ski-in-february,
   /best-places-to-ski-in-january. Several are `blocked` (a change is being measured); do the ones that are not.
3. **AI citation gaps that match pages we already have:** "ikon vs epic pass which is better", "which ski resorts are
   on the epic pass", "mammoth mountain snow forecast", "park city snow forecast this week", "vail snow forecast".
4. **Index check on 12/14** for the 12/5 to 12/7 pushes (0 of 8 drive routes seen in search so far).

5. **Christmas pages, before the window closes (new 12/10).** Christmas searches peak now and end 12/25
   ("will it snow on christmas": 14,800 Google searches in Dec 2025, 720 in Jan; DataForSEO). Our Christmas pages get
   impressions and no signups: /best-ski-resorts-for-christmas (371 impressions, 0 signups), /christmas-in-lake-tahoe
   (position 6.6, 369 impressions, 0 signups), /guides/holiday-ski-trips (490 impressions). All `guard: auto`. Put
   `shared/calendar_cta` right after the short answer where it sits lower down. /white-christmas-odds is `blocked`;
   leave it.
6. **Android is live (12/9).** Checked 12/10: no page views say "coming soon" or iPhone only. Where a page shows
   only the App Store badge, add the Google Play badge next to it.

7. **Bing URL submit failed 12/11 (new).** loop.json `indexing.bing_submit` at 5:30 MT: HTTP 400, "exceeded your daily url
   submission quota: 100". Most likely the first batch sent when the job shipped on 12/10 used the day's quota (Bing's day may
   not match Denver's). If 12/12 fails too, check that only one job submits each day (config/recurring.yml, 5:30 MT).
   **12/12:** no error, but `sent: 0`, "Bing daily quota already used" at 5:30 MT, two days running. Something else is
   using the 100 a day, or Bing's quota day resets after 5:30 MT. Check config/recurring.yml for a second submitter and
   try moving the job later in the day.

8. **21 crews in one hour (new 12/12, check before anything else counts on it).** PostHog: 21 `crew_created` on
   12/11 between 3 and 4pm CT, all from `snowway-server`, platform Website, 21 different ids, almost no app or page
   activity around them. The week before had 0 to 4 a day. Look at those Crew rows (names, members, emails, IPs if
   logged). If they are a bot or a test, remove them and add a guard (rate limit or honeypot on crew create). Until
   then the growth lead reports reach with and without them (117 vs 96).

9. **Signup numbers disagree (new 12/13, check with #8).** loop.json `signups_last_week` says 25 signups, 16 of them
   from /resorts/grand-targhee with platform `unknown`. But `audience.email_reachable` stayed at 39 to 40 all week, and
   PostHog has 1 `email_signup` since 12/10. Find out what those 16 rows are (bot, test, unconfirmed, or a counting
   bug) before anyone builds on the Grand Targhee number. If it's a bot, same guard as #8.

10. **PNW storm this week (new 12/13).** /where-is-it-snowing at 12:04am MT 12/13: Mt. Baker 44.8", Stevens Pass 43.5",
   Snoqualmie 40.1", Crystal 38.2" in the next 7 days. /pacific-northwest-snow-totals and the Stevens, Snoqualmie,
   Baker and Crystal resort pages will get the visits. Make sure each shows the storm alert or calendar signup box in
   the first third (most readers stop at 18% scroll). /pacific-northwest-snow-totals lists 9 resorts; Mt. Baker has no
   station there, so a reader looking for Baker finds nothing. Worth a line pointing to its forecast.

Done since 12/8: winter town pages got the calendar box after the short answer (12/9, measure 12/16).

## Not this week
New page types with no signup path. Gear pages. Anything that needs a new data source.
