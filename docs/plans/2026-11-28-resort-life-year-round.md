# Snow Way: resort life all year (bike parks, resort golf line, après, partners)

Written 2026-11-28 from a planning chat with Justin. **Status: bike parks started 2026-11-29 (Justin moved it up from February so pages age before the April season).** Built: /bike-parks hub, 77 park pages, state pages, near me, 3 guides, 2 tools. Data: db/bike_parks.yml. Kill rule below still applies. Full research: `~/.mckelvey/idea-reports/2026-11-28-mtb-golf-snowway-model.md`.

## The idea in one line
Snow Way covers **mountain resorts all year**, not just snow: ski and snowboard in winter, resort bike parks in summer, and the après culture across both. The scope is set by **place (resorts), not by sport**.

## What's in and out
| In Snow Way | Not in Snow Way |
|---|---|
| Bike parks at resorts Snow Way already tracks (`db/resorts.yml`, 214 resorts) | Trails that aren't at resorts (Texas, city trail systems). If bikes work, that becomes a separate brand on its own domain later. |
| One "Golf" line on a resort's summer page (course name, link, tee times) | A golf section or a golf app. Justin isn't into golf, and resort golf searches are mostly people looking for the club's own site. |
| Après guides (outfits, best après bars by resort) with affiliate links | Inventory or merch production (see section 5, back burner) |
| A spring travel mention of partner trips (section 6) | Any use of the word "Masters" or Augusta National marks |

## 0. Gate: don't start until Snow Way's winter money reads are in
Justin is happy for Snow Way to stay a passion project, but bikes only start if winter shows it can earn.
- Reads: **12/02** (Black Friday clicks and orders) and **12/22** (email signups per placement, gear guide click rate). Baseline: `ai-search-clients/snowway/research/2026-11-24-capture-affiliate-baseline.md` (Amazon $0.40 in the month to 11/24, 33 clicks, 1 order; 6 email signups in 28 days; about 189 Google clicks a week).
- **Go in February 2027 if either is true:** affiliate + lodging earn over $100/month, or email signups pass 100/month.
- If neither: keep Snow Way winter-only and recheck in spring.

## 1. Bike parks (start February 2027, live before the April season)
**Why:** bike searches peak April to September, which is exactly when snow traffic dies. Same resorts, same people, and Justin ran a bike shop and rides.

**Demand (Google US, DataForSEO, pulled 2026-11-28):**
| Search | Per month | Summer peak | Difficulty |
|---|---|---|---|
| bike park near me | 22,200 | 27,100 | 28 |
| mountain bike trails near me | 27,100 | 40,500 | 17 |
| trestle bike park | 5,400 | 12,100 (Jun/Jul) | n/a |
| keystone bike park | 1,900 | 4,400 | 5 |
| angel fire bike park | 1,900 | 3,600 | 5 |
| snowshoe bike park | 590 | 1,000 | 2 |
| mountain bike size chart | 5,400 | 8,100 | 4 |
| mtb tire pressure | 2,400 | 3,600 | 7 |
| mountain bike helmet | 14,800 | 18,100 | 3 |

**Build:**
1. **Data:** add a `bike_park` block to resorts that have one (start with ~20): lift ticket price (bike season), season dates, trail count by level (green/blue/black/pro), rentals (price range, brands), skills clinics, kids/beginner friendly, nearest town. Same rules as `db/resort_facts.yml`: only facts read from the resort's own page, with the date read.
2. **Pages:** `/bike-parks` index (filter by state, level, price) and `/bike-parks/<resort-slug>` per park. Titles like "Trestle Bike Park Guide 2027: Lift Prices, Trails by Level, Rentals". TL;DR first, a facts table, FAQ, links to the resort's winter page and back.
3. **First 20 parks** (resorts already in `db/resorts.yml`): Winter Park (Trestle), Keystone, Angel Fire, Snowshoe, Mammoth, Big Sky, Sun Valley, Park City, Breckenridge, plus the next 11 by search volume (pull with DataForSEO before building).
4. **Tools, like Snow Way's calculators:** mountain bike tire pressure calculator, mountain bike size chart (by height and riding style).
5. **Gear guides (summer):** helmets, shoes, knee pads, gloves, best e-MTB for bike parks. Same format and affiliate rules as the winter gear guides.
6. **Lodging:** summer dates on the Stay22/Booking/Vrbo links on bike park pages (the `lodging` affiliate type already exists in `AffiliateClick`).
7. **Weekly email:** switch to a summer edition in April (bike park openings, deals, a ride report).
8. **Resort pages:** add a "Summer" tab or section on each resort page linking to its bike park page.
9. **After shipping:** sitemap, IndexNow/Bing submit, Search Console indexing requests (same routine as winter pages).

**Affiliate programs to apply for in January 2027 (needs Justin's login, he applies):**
- Competitive Cyclist: 5 to 12%, average order over $250, 30-day cookie, via AvantLink or Impact (their own page: competitivecyclist.com/info/affiliate-program)
- REI (already listed in Snow Way's `AffiliateClick` patterns, not yet applied for)
- Trek via AvantLink: about 4 to 5% on bikes, 8% on parts (third-party roundup, confirm)

**Justin's part:** 3 short "my take" notes from his bike shop years (what to rent vs bring, first bike park day mistakes, sizing). No invented personal claims: only what he writes.

**Measure:** baseline = 0. Reads monthly from May. **Kill rule:** if bike pages get under 2,000 Google clicks a month by **2027-08-01**, stop adding bike pages (keep what exists).

## 2. Resort golf (one line, no section)
- Add an optional `golf` field to a resort's summer facts: course name, official link, one-line description. Show it on the resort's summer section only.
- Demand is real but navigational (people want the club's site): Breckenridge Golf Club 6,600/mo (18,100 in July), Sun Valley golf 1,000, Park City golf 1,000, Big Sky golf 720, Vail golf 590.
- No golf gear guides, no golf pages. Revisit only if Justin asks.

## 3. Après (winter, can start this season)
- "apres ski outfit": 9,900/mo, **33,100 in January**, 27,100 in December. "apres ski hat": 480/mo (1,300 in Dec/Jan).
- Page: an après outfit guide with affiliate picks (same rules as gear guides). Optional later: "best après bars at <resort>" on big resorts, facts only from the venue's own pages.
- This page is also the test for the gear line in section 5: track which items get clicked.

## 4. Seasons at a glance
| Months | Snow Way leads with |
|---|---|
| Nov to Mar | Snow, passes, lift tickets, gear, Christmas/holiday pages, après |
| Apr to May | Spring skiing, bike park openings, summer pass deals |
| Jun to Sep | Bike parks, summer lodging, bike gear, a golf line on resort pages |
| Oct | Pass sales, snow forecasts, opening dates |

## 5. Snow Way gear line (back burner, Justin's dream)
Justin wants an après/resort humor gear line someday (model: Ski Town All-Stars in Vail, about 1,000 brand searches a month, sells hats). Order of operations:
1. Build the audience first (weekly email + social with Justin's humor).
2. Après outfit guide (section 3) shows what people click.
3. Test 2 to 3 designs with print-on-demand (no inventory, no upfront cost). Only order stock after something sells.
Don't start before the email list is meaningfully bigger. No date set.

## 6. Partner trips (idea only)
Justin built **Augusta Reserved / Rampart** (augustareserved.com): a tournament-week group package in Augusta, April 4 to 11, 2027, $65,000 to $80,000 per group of 8, $25,000 deposit, with a partner program that pays a commission per booking (/partners).
- Snow Way readers mostly aren't that buyer, so at most **one line on a spring travel page** with Justin's partner link.
- **Never use "Masters", "Augusta National" or their marks** on Snow Way. Augusta National protects them; the Rampart site itself never names the tournament. Say "Augusta in April" or "tournament week."
- Open questions for Justin before anything ships: is he a partner in Rampart or only the builder, and what is the commission?

## Rules that still apply
- Facts and prices only from the resort's/brand's own pages, with the date read.
- `bin/rails test` chained with `&&` before any commit or push.
- Affiliate disclosure next to links (Amazon rules verified 11/24).
- Every change gets a baseline and a read date.
- Drafts only for any outreach (bike parks, shops, partners). Justin sends.
