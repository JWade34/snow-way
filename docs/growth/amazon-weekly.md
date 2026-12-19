# Amazon clicks: weekly check

Goal (Justin, 12/19/2026): as much traffic as we can, then as many of those visitors as possible clicking an Amazon link.
Any purchase in Amazon's 24-hour window after a click earns, so a click on any item counts.

Check every Monday. Add a row to the log, compare with last week, then make one or two changes from "What to fix".

## How to pull the numbers (PostHog project 342148)

Weekly totals:
```sql
SELECT toStartOfWeek(timestamp, 1) AS week,
  countIf(event = '$pageview' AND properties.$host = 'snowway.app') AS views,
  countIf(event = 'affiliate_click' AND properties.href ILIKE '%amazon%') AS amazon,
  countIf(event = 'affiliate_click' AND NOT properties.href ILIKE '%amazon%') AS other_aff
FROM events WHERE timestamp > now() - INTERVAL 35 DAY AND event IN ('$pageview', 'affiliate_click')
GROUP BY week ORDER BY week
```

Pages by views, with Google, ChatGPT and Amazon clicks (last 30 days):
```sql
WITH pv AS (SELECT properties.$pathname AS page, count() AS views,
  countIf(properties.$referring_domain ILIKE '%google%') AS google,
  countIf(properties.utm_source ILIKE '%chatgpt%' OR properties.$referring_domain ILIKE '%chatgpt%') AS chatgpt
  FROM events WHERE event = '$pageview' AND timestamp > now() - INTERVAL 30 DAY AND properties.$host = 'snowway.app' GROUP BY page),
ac AS (SELECT properties.page AS page, count() AS amazon FROM events
  WHERE event = 'affiliate_click' AND properties.href ILIKE '%amazon%' AND timestamp > now() - INTERVAL 30 DAY GROUP BY page)
SELECT pv.page, pv.views, pv.google, pv.chatgpt, coalesce(ac.amazon, 0) AS amazon
FROM pv LEFT JOIN ac ON ac.page = pv.page ORDER BY pv.views DESC LIMIT 40
```

Clicks by box (`data-placement`): group `affiliate_click` on `properties.placement`.

Earnings: Amazon Associates reports (Justin checks, Claude has no login): https://affiliate-program.amazon.com/home/reports

## Log

| Week of (Mon) | Views | Amazon clicks | Other affiliate clicks | Amazon $ (Justin) | Changes made that week |
|---|---|---|---|---|---|
| 11/16 | 690 | 11 | 14 | | |
| 11/23 | 1,113 | 30 | 14 | | |
| 11/30 | 2,191 | 24 | 14 | | |
| 12/07 | 1,624 | 17 | 21 | | Google drop starts about 12/8 |
| 12/14 (to 12/19) | 940 | 5 | 3 | | Template fix 12/18, sitemap dates 12/18. 12/19: named reviewer picks replace search buttons (f02c85f) |

Baseline 12/10: Amazon $20.88 for the last 30 days (106 clicks), about $0.20 earned per click.

Justin's hypothesis (12/19): clicks are the goal, because Amazon pays on anything the visitor buys in the 24 hours after
a click, not only the item we showed. Test it weekly:
- Earnings per click = Amazon $ / Amazon clicks. If it holds steady while clicks rise, more clicks means more money.
- In the Amazon Orders report, count items bought that we never linked. That share is the indirect income.
Rules that still apply: links must be clearly Amazon (no disguised links, no rewards for clicking), and no Amazon
links in emails (Amazon does not allow them there; ours have none).

## What the data says (30 days to 12/19)

- Gear guides make almost all the Amazon clicks. best-heated-socks: 70 views, 34 Amazon clicks.
  best-snowboard-brands 9 of 44, best-ski-brands 5 of 28, ski-size-chart 4 of 38, ski-boot-bag 2 of 33.
- By box: guide inline picks 46 clicks, the resort gear box 12, Black Friday box 4.
- Big pages with zero Amazon clicks: home (534), where-is-it-snowing (121), best-places-to-ski in December/February/January
  (68/67/39, mostly Google), ikon-pass-resorts (62), powder-report (59), indy-pass-resorts (44),
  wrightwood-snow-forecast (36, all ChatGPT), epic pages.
- The gear guides got their traffic from Google, so the Google drop hit Amazon clicks hardest (30 a week down to 5).

## Changes to measure

- **12/19 (f02c85f):** the generic Amazon search rows (0 clicks 12/10-12/19) became 3 named reviewer picks with a reason:
  ActionHeat AA heated socks, Ignik hand warmers, OCOOPA UT3 PRO, plus a guide link. The heading is gift-themed through 12/21.
  Placements: home_gear, snowing_gear, month_gear, powder_report_gear, resort_top_gear, region_gear, compare_gear,
  and new ones: pass_gear (Ikon/Indy/other pass pages, near the top), epic_day_pass_gear, place_gear (town forecasts).
  Check on 12/28: clicks by placement since 12/19. If a placement still has 0, move it higher or try other picks.

## What to fix, in order

Done 12/19: fix 1 below (named picks on the big pages).


1. Send visitors from big pages to the gear guides. Add a short "Gear for this trip" row with 2 or 3 picks
   (heated socks, goggles, hand warmers) near the top of where-is-it-snowing, the month pages, powder-report,
   the pass pages and the forecast pages. Measure each by its own data-placement.
2. Make the converting guides stronger, since they are the money: fresh prices and picks, a comparison table,
   and links to them from every resort page's gear box.
3. Win back Google for the gear guides first (request indexing in Search Console for the top 5 guides).
4. New gear guides only where search demand is proven (check keyword volume first). They are hand-written, not templates.
5. Grow non-Google traffic: ChatGPT (forecast pages), Bing, the app, email, Instagram.
