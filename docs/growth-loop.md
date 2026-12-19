# Weekly growth loop (Claude runbook)

Goal, in this order: (1) new traffic, clicks and AI citations through SEO, GEO and AEO, then (2) page changes that turn
that traffic into email signups and affiliate clicks. Rules from Justin: only make moves that improve a page, never regress
what already works, and every change must look solid on a phone and a desktop (`docs/ux-checklist.md`).

## Inputs
- `GET https://snowway.app/admin/loop.json` with `Authorization: Bearer $LOOP_API_TOKEN`: 28-day page stats, the guard verdict per page,
  queries per page, content gaps, the change ledger, plus:
  - `conversion`: pages with 15+ search clicks in 28 days that convert below the site average, ranked by missed signups
    and affiliate clicks (rates are per 100 search clicks, our visit proxy).
  - `signups_last_week`: signups by form page and first landing page, by platform, and the pages with the most
    search clicks and no signups.
  - `citation_gaps`: questions from the latest AI citation check that no engine cited Snow Way for, with the sites cited instead.
- The Monday email / `/admin/growth` for the human view.

## Every Monday
0. **Amazon check first (Justin's money goal, 12/19/2026):** follow `docs/growth/amazon-weekly.md`. Pull the weekly totals and
   the page table from PostHog (project 342148), add a row to its log, and pick one or two fixes from its list.
   The cloud routine has no PostHog connector, so it leaves this step to the next Mac session.
1. Read loop.json. Skip pages whose `guard` is `blocked` (too little data, or a change is already being measured).
   A page takes one change at a time, so pick one change per page (a title and a description on the same page: the
   second one gets skipped).
2. **SEO (up to 5 changes), highest expected gain first:**
   - **Opportunity pages** (position 4–15, low CTR): rewrite the title and/or description to match the queries the page actually gets
     (see `page_queries`). Keep titles ≤70 chars, descriptions 50–160, unique, answer-first, no clickbait, "| Snow Way" suffix.
     Keep the page's main topic word in the title unless the page's biggest queries don't use it (check `page_queries`).
   - **Content gaps**: a query with impressions where we rank >10. Improve the matching page (add a section, FAQ, internal link) or
     propose a new page if nothing fits. Content edits are code commits; log them as `kind: content`.
3. **AI citations (up to 2 changes)** from `citation_gaps`. Find the page that should answer the question (or note that none
   does). Make it the easiest page to quote: a 1–2 sentence direct answer at the top, the key numbers in a small table with
   sources, the question as an FAQ entry (FAQPage markup comes from the `faqs` local), and a dated "Updated" line. Look at what
   the cited sites have that we don't (a number, a comparison, a list) and add it only if we can source it. Log as `kind: content`
   with `goal: citation` and `questions:` (exact lines from `config/ai_queries.yml`). These go live even on pages with too
   little search data and are judged by the next AI citation check, not search clicks.
4. **Conversion (up to 3 changes; signups are a focus this season)** from `conversion.pages`, highest score first, and
   `signups_last_week.no_signups` (most search clicks, no signups; the Monday email lists the same). Run `bin/ux-check --base https://snowway.app <path>`
   to see where the email box and affiliate links sit. Typical fixes: an email box (existing partial) right after the short answer
   when the only one is at the bottom of a long page; an affiliate link next to the sentence that recommends the product; a clearer
   button label. One move per page, never a pop-up, never weaken an existing call to action. Log as `kind: content`.
4. **Score the growth pushes (loop.json `initiatives`, `backlinks`):** every push in db/growth_initiatives.yml shows
   pages seen in search, impressions, clicks, signups, affiliate clicks and AI visits since launch and in the last 7 days.
   Links: quality linking sites (spam score under 30) vs the launch baseline of 5 on 12/5. Add a row to the yml for every new push.
   A search push with 0 of N pages seen in search after 14 days: request indexing for those pages first.
4a. **Formats AI engines cite (from Bing AI Performance, docs/geo-checks/2026-12-05-copilot.md):** Copilot cites
   how-to guides (ski trail ratings, camber vs rocker), drive routes (/getting-there), best-time pages and price-date pages,
   not forecast pages. When choosing new pages, favor those formats: one new `/getting-there` route a week from
   db/routes.yml (highest DataForSEO volume first, every fact sourced, then `bin/rails route_pages:drives`), and
   answer-first explainers. Check that the most-cited pages carry the powder calendar box (`shared/calendar_cta`)
   above the FAQ.
4b. **Data study (one a week):** follow `docs/growth/data-studies.md`. Pick the next study from its backlog (or a
   better one from DataForSEO volume plus loop.json `query_gaps` / `citation_gaps`), build it answer-first from data in the
   repo or fetched sources only, link it from 2-3 related pages, and mark it shipped in the backlog. Seasonal studies
   go first when their search peak is close (white Christmas odds must ship by about Dec 10).
4c. **Affiliate boxes (every week, one test at a time):** read loop.json `affiliate_placements` (clicks per box: 7 days,
   the 7 before, 28 days, merchants, top pages). For rates, count PostHog `affiliate_click` by `placement` against `$pageview`
   for the same page type (clicks per 1,000 views). Then:
   - **Keep** boxes that earn. **Cut** a box with 0 clicks after 28 days on pages with 500+ views; it only adds length.
   - **Test one change a week** on the weakest box with real traffic: move it higher (readers stop early: median scroll is 18%
     on resort pages, 36% on guides), swap items (impulse buys like hand warmers and socks first), or reword the heading.
     Note the before numbers in the commit message and check them 14 days later.
   - **Copy what wins:** when a box beats the others per 1,000 views, try its position or items on the next busiest page type.
   - Rows come from `GearPicks` (app/models/gear_picks.rb) and `shared/gear_strip`; booking rows from `shared/trip_deals`
     and `comparisons/book_both`. Every new box needs its own `data-placement`. Never more than one Amazon row above the fold.
5. **Who decides:** content and conversion edits go live on deploy, so check the page's `guard` first.
   - `auto`: commit to main.
   - `approval` (winner or high traffic): don't touch main. Push a branch `claude/proposal-YYYY-MM-DD-<slug>` with the change and the
     before/after screenshots under `docs/proposals/YYYY-MM-DD/`, and list it in the summary. When Justin OKs it, merge, and add the
     ledger entry with `approved: true`.
6. Write title/description proposals and `kind: content` ledger entries to `db/seo_proposals.yml` (path, kind, value, reason).
   The deploy applies them through ChangeGuard: low-traffic pages go live automatically; winners and high-traffic pages wait for
   Justin in /admin/changes.
7. **UX gate:** for every page a code change touches, run `bin/ux-check --serve <paths>` and review the screenshots against
   `docs/ux-checklist.md`. Any FAIL, or a screenshot that looks worse than before, means fix it or drop the change.
8. Run `bin/rails test` (the SEO guard checks titles, descriptions, links). Commit and push only if green and the UX gate passed.
9. Never touch a page marked `winner` without a proposal Justin approves. Never change rankings, prices, or facts without a source.
10. **October 15 to December 31 only: refresh opening dates.** In `db/resort_facts.yml`, check every resort that is not `opened` and
   whose `opening_date` is past or within 7 days, plus big names with no date yet. Mark `opened` (with the real opening day) or move
   the date only when a fetched source confirms it: the resort's own site or press release, the Vail Resorts or Alterra newsroom,
   or dated local news. Unconfirmed entries stay as they are. Never use a URL you did not fetch. Set `checked_on` only when the pass
   prices in the same file were re-verified too; otherwise leave it.

## Measurement (automatic, in the app)
- Each change is compared 28 days before vs after, against untouched pages in the same section. Worse → reverted automatically
  (title/description) or flagged `needs_review` (content: revert the commit). Results show in /admin/changes and the Monday email.

## Monthly
- ChatGPT citation check (same five questions, `docs/geo-checks/`). Note who gets cited and why.
- Bing AI Performance (Copilot) read by hand: bing.com/webmasters, AI Performance, Pages tab. Save a dated note in
  `docs/geo-checks/` (no API for this report).
- Review slipping pages and seasonal timing (e.g. Southern Hemisphere guides before June, opening dates in October).

## Schedule (cloud routines, claude.ai/code/routines)
- **Mondays 15:00 UTC** (8am Mountain in winter), after the 7am email: the full loop above.
- **Thursdays 15:00 UTC, December–February only**: add-only. New FAQ answers, sections, internal links or guides for
  queries that took off that week. Never edits existing titles, descriptions or copy, and never touches seo_proposals.yml.
  The UX gate (step 7) applies.
- Both need `LOOP_API_TOKEN` in the routine's cloud environment (Default). Without it they stop and change nothing.

- **Daily 13:00 UTC (6am Mountain): content.** One new answer-first page or section a day for a real query gap, AI
  citation gap or upcoming seasonal search, sourced and gated, logged in `docs/growth/content-log.md`. Skips the day
  when nothing clears the bar. The Thursday add-only run overlaps with it; Justin can turn Thursday off in claude.ai/code/routines.

## Growth lead (since 2026-12-08)
- Runs every morning on Justin's Mac (`bin/growth-lead`, launchd 6:30am Mountain), review runs Mon and Thu. It owns the
  goal (docs/marketing/goals.yml) and writes `docs/marketing/focus.md`. All three routines below read focus.md first.
  Runbook: docs/marketing/growth-lead.md.

## Routine IDs
- Monday loop: trig_01TNEf8zpaYbCiH79Ph4v9ru (Opus since 2026-12-02) · Thursday (Dec–Feb): trig_01TDn5xU3nK2f8EGKGe2tH8V
- Daily content (13:00 UTC, Opus, no connectors): trig_01GDXjDgNJ5QSBvVyPiFPQXt
- One-off pass price + opening status recheck, 2026-11-16: trig_01WwRgiDJ5qhUJHRLAwtX3QT
- All run in the Default environment with no connectors. Check a run: RemoteTrigger list_runs → get_run_log.
