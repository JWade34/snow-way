# SnowWay revenue plan, Dec 2026 to Mar 2027 (written 12/8/2026)

**Why this exists:** Justin's income plan (`mckelvey-hub/docs/plans/2026-12-07-10k-recurring-by-feb.md`) needs $10K a
month of recurring revenue by Jan 31, because the W2 ends after February. That plan says SnowWay is "hundreds a month,
not thousands, by Feb" and should run hands-off. This doc tests that with real numbers now that iPhone 2.0 (Plus,
crew trips, ski day tracking) was submitted on 12/8 and the holiday ski season is starting.

**Short answer: the 10K plan is right.** SnowWay can land about $150 to $500 in January and maybe $300 to $800 in
February. It is the best long-term asset Justin owns (OpenSnow makes mid-seven figures, 80% from subscriptions), but
this season it builds the list and the subscriber base for next season. It should take **10 minutes of Justin's day,
not more.** Everything below is ranked by money times speed, with that limit in mind.

**Counting rule (same as the 10K plan):** only money that has landed counts. Apple pays about 33 days after the
month ends, so January App Store sales arrive in early March. Trials, clicks and "crews made" count for $0.

**Justin's 12/8 priority still stands:** all effort on growth (the 1,000 reachable people goal in
`docs/marketing/goals.yml`). Every money move here is also a growth move or costs growth nothing.

---

## 1. Today, with numbers (pulled 12/8)

Source: `snowway.app/admin/loop.json` (data through 12/7, last 28 days) and `docs/RUNNING_LIST.md`.

| | Last 28 days | 28 days before |
|---|---|---|
| Google clicks | 1,263 | 79 |
| Google impressions | 246,166 | 12,633 |
| ChatGPT visits | 848 | |
| Email signups | 39 (25 last week, 16 from the Grand Targhee page) | 2 |
| Affiliate clicks (Amazon, Stay22, others) | 163 | 8 |

- **Money landed so far: about $0 that we can see.** No affiliate commission has been recorded yet (the admin
  revenue view waits on "the first commission in any network dashboard"). Plus isn't on sale until Apple approves 2.0.
  The $19 web Founding membership is built but hidden until Justin sets up Stripe (running list #1).
- **Where affiliate clicks come from:** gear guides, not lodging. Heated socks 32 of 43 visits clicked out, snowboard
  brands 21, ski brands 9. Lodging pages had about 15 clicks in total.
- **People:** about 30 email subscribers on 12/4 plus about 25 signups last week; about 150 monthly app users (12/4).
  App Store downloads only show in App Store Connect.
- **Plus prices in 2.0 (all live in build 10):** Trip Pass $4.99 for 7 days (doesn't renew), yearly $14.99 at a
  founding price with a 7-day free trial, founding lifetime $39.99. No monthly. Apple keeps 15% (Small Business
  Program), so we get about $4.24, $12.74 and $33.99.
- **Traffic is about to jump.** "snow forecast" averages 60,500 searches a month and hit 301,000 in January 2026.
  Tahoe peaks in December, ski conditions in February (DataForSEO, `docs/marketing/2026-12-growth-plan.md`).

## 2. The honest math for January

**Plus.** If January brings about 400 to 800 iPhone users and 2% to 4% buy something (a normal range for a
freemium utility; our real rate is unknown until 2.0 has sold for 2 weeks), that's 8 to 30 purchases. At an average
of about $12 after Apple's cut: **$100 to $360.** The yearly plan is $1.06 a month to us, so Plus is mostly one-time
cash this season, not recurring revenue.

**Affiliate.** If clicks reach 400 to 600 in January and Amazon pays about $0.15 to $0.30 per click (3% to 4% on
$50 to $80 gear carts), that's **$60 to $180**. Stay22 pays about $6 to $11 per booking (`docs/JUSTIN_TODO.md`); a few
crew-trip bookings add **$20 to $60.**

**Total January: about $150 to $500.** February (Presidents' Day, the "ski conditions" peak) could reach $300 to $800.
**Season ceiling, Dec to Apr: about $2,000 to $4,000,** unless Apple features the app. A feature can mean thousands of
installs in a week. It's a lottery ticket, but a free one, and we already hold three (see move 4).

**What would change the answer:** a sponsor (move 5) is the only path to "thousands" this season, and it needs the list
to pass about 1,000 first.

## 3. The five fastest money moves, ranked by money times speed

| # | Move | January money | Speed | Justin's time |
|---|---|---|---|---|
| 1 | Plus at the moments people want it: trip, alert, season | $100 to $360 | Starts the day 2.0 is approved | 0 (release button) |
| 2 | Gear affiliate for holiday gifts and January gear-up | $60 to $180 | Live in days | 0 |
| 3 | Crew trips that book lodging (Stay22) | $20 to $60, grows with crews | Live now on the web, in 2.0 on iPhone | Share his own crew |
| 4 | Apple features and events (Christmas, MLK, Presidents' Day) | $0 to thousands | Christmas event already live | 30 min, once, by Jan 15 |
| 5 | One local sponsor for the Thursday Powder Report (Feb test) | $100 to $250 a month each | Only after about 1,000 reachable people | 5 notes in late January |

### Move 1: Plus where people already want it
The paywall rules in `docs/plans/plus-purchase-flow.md` stay (no paywall at launch, one ask per session, free features
never move behind Plus). What changes is *where* the ask shows up:
- **Trip Pass at trip time.** Most people ski one trip a year (Justin, 12/7). When a crew trip is 3 to 7 days out,
  the trip screen offers "Your trip, hour by hour: 14 days at mid-mountain and the summit, the 5 AM overnight total"
  with the $4.99 Trip Pass. Every person on the crew sees it, not just the person who made it. Five people on a trip
  are five chances.
- **Alerts past 3 resorts.** Already the Plus trigger in 2.0. The headline names the resort they just tried to add.
- **Season logbook on day 8.** Free keeps the last 7 ski days. The 8th tracked day is the moment the yearly plan
  makes sense.
- **Measure from day 1:** paywall shown (from which trigger), trial started, purchased by product, day-0 cancels,
  refunds. Into the Monday scoreboard.

### Move 2: Gear money in the gift and gear-up window
Gear guides already pull most affiliate clicks. Fastest wins, all Claude's work:
- **Gift guides before Dec 15.** `/guides/gifts-for-skiers` and `/guides/gifts-for-snowboarders` exist (the
  snowboarder one had 127 impressions, 2 clicks). Refresh both with in-stock picks and prices checked that day, link
  them from the heated socks page (our best converter) and the 12/11 Powder Report.
- **Fix pages that rank but get no clicks.** "alternatives to rossignol" (9,123 impressions, position 4.1, 0 clicks)
  and "alternatives to burton" (6,080, position 6.2, 0 clicks): titles and opening lines that answer the question
  directly. Uses the loop's usual title-test guard.
- **January gear-up pages:** heated gloves (already converting), ski size chart (27 visits, 6 clicks) get an
  "if you're buying this week" pick at the top.

### Move 3: Crew trips that book a place to stay
The crew page already shows "Places to stay in [resort] for the crew" with the trip's dates and head count (Stay22,
dated). 2.0 puts crew trips at the center of the app. The money depends on how many crews make a trip:
- Every crew trip email (a few days before the trip) leads with places to stay.
- The Snow Way 2.0 special edition to Justin's newsletter (Kit draft 27429160, the morning after approval) and the
  holiday posts in Metricool all point at "plan the trip with friends".
- 2.1: "Plan a trip here" on every resort page (built 12/8, A5e) sends more people into trips.

### Move 4: Apple featuring and In-App Events
Already done: Christmas Week Powder Watch event (Dec 19 to Jan 3, live), MLK Weekend Powder Watch (approved, Jan 8 to
18), App Launch and New Content nominations. **Still to do: the Presidents' Day event and nomination by Jan 15**
(final draft in `docs/design/featuring-nomination-presidents-day.md`; needs 2.0 live). Rotate the promo text to the
MLK line on Jan 4. Cost $0. Upside is the only "thousands" outcome that needs no selling.

### Move 5: One local sponsor (February test, only if the list is ready)
A ski shop, rental shop or lodge pays to be "presented by" in one region's Thursday Powder Report and that region's
forecast page. Worth about $100 to $250 a month each at 1,000 to 3,000 readers. **It's the only move that needs
Justin to sell**, so it waits until the reach goal is past about 1,000 and YNC/consulting sales are on track. Claude
prepares a one-page sheet (readers by region, opens, clicks) and 5 named targets in late January; Justin decides
whether to send.

**Not in this plan:** a Stripe web checkout for Plus (parked 12/8 until about 100 Plus sales a month), paid
B2B widgets for shops (the free pass widget outreach builds links first; a paid tier only after a shop asks), any new
app feature that doesn't sit on a purchase or a booking.

## 4. Who does what

**Claude (automatic or in the repo):** the weekly loop, gift guide refresh, title tests, the 2.1 builds below, the
Monday scoreboard, Kit special edition timing, Metricool drafts, App Store promo text rotation drafts, the sponsor sheet.

**Justin, about 10 minutes a day:**
1. Approve the Metricool posts that are waiting (2 minutes).
2. On a storm day, post the storm card from /admin Share cards (2 minutes).
3. Once a month, log into Stay22 and Amazon Associates and read the commission number, so it can be counted (5 minutes).
4. One-time: press Release when Apple approves 2.0, submit the Presidents' Day nomination by Jan 15, decide the
   items in section 8.

## 5. Builds that unlock money (2.1, nothing else)

| Build | Unlocks | Status |
|---|---|---|
| Trip Pass offer on the trip screen, 3 to 7 days before, shown to every crew member | Move 1 | To build after 2.0 approval |
| Plus purchase events in the Monday scoreboard (paywall shown by trigger, trial, purchase, product) | Measuring move 1 | To build |
| "Plan a trip here" on resort pages | Moves 1 and 3 | Built 12/8 (A5e) |
| Affiliate revenue on admin: a monthly manual entry per network | Counting landed money | Running list "later"; build when the first commission shows |
| Empty "This season" box hidden on new crews | Crew polish | Built 12/8 (A5f) |

## 6. Week by week

**Dec 8 to 14: 2.0 goes live**
- Apple review (submitted 12/8 10:49 AM). Justin presses Release on approval.
- The next morning: the newsletter special edition goes out (Kit 27429160); Snow Way holiday posts point at trips.
- Claude: gift guide refresh, the two "alternatives" title fixes, Trip Pass offer build for 2.1.

**Dec 15 to 21: holiday trips**
- Christmas Week Powder Watch runs from Dec 19. Crew trip emails go out for trips that week.
- 2.1 submitted with the Trip Pass offer and Plan a trip here.
- First read of Plus: paywall shown, trials, purchases.

**Dec 22 to Jan 4: peak trips**
- Light touch. Storm cards on storm days.
- Dec 28: read the first two weeks of Plus. If fewer than 1 in 100 iPhone users opened Plus, change the trigger
  headlines, not the price.
- Jan 4: promo text switches to the MLK line.

**Jan 5 to 18: January search peak and MLK**
- MLK Weekend Powder Watch event runs Jan 8 to 18. MLK data study pitched to ski-town papers (drafted by Claude,
  Justin sends or skips).
- **By Jan 15: Presidents' Day event and nomination submitted.**

**Jan 19 to 31: count it**
- Jan 31 scoreboard: landed money (Stripe if any), App Store proceeds for December (arrives about early January),
  affiliate commissions from the dashboards.
- Sponsor decision: only if reachable people are past about 1,000.

**Feb 1 to Feb 16: Presidents' Day**
- Event runs; Plus triggers tuned from January's data. Sponsor test, if approved: 5 notes, 1 region.

**Feb 17 to Mar 31: spring trips**
- Spring break trips in crews. Season wrap: what sold, which trigger worked, what to build for 2027-28 (the season
  when the yearly plan actually renews).

## 7. Scoreboard (Monday email, existing season scoreboard plus these)

| Number | Where it comes from |
|---|---|
| Plus: paywall shown by trigger, trials, purchases by product | App events (2.1 build) |
| Apple proceeds | App Store Connect, monthly |
| Affiliate clicks by network and page | loop.json |
| Affiliate commission landed | Stay22 and Amazon dashboards, monthly manual entry |
| Crews made, trips set, "places to stay" clicks | Admin |
| iPhone first-time downloads | App Store Connect |
| Reachable people (goal 1,000 by Dec 31) | goals.yml |

## 8. Decisions for Justin (5)

1. **Decided 12/10: one founding offer, the app's $39.99 lifetime; the $19 web version is retired.** **One "founding" offer, not two.** The web Founding membership is $19 (Stripe, hidden); the app's founding
   lifetime is $39.99. Two founding prices will confuse people. My recommendation: keep the app's $39.99 lifetime and
   retire the $19 web version, since the web checkout is parked anyway.
2. **Apple Search Ads, a $150 cap test in January?** Only if the first two weeks show at least 2% of new iPhone users
   buying something; otherwise ads lose money. My recommendation: yes, with that condition, on "snow forecast app" and
   "ski trip planner".
3. **Trip Pass offer to every crew member,** not just the trip's creator (still one ask per session). My
   recommendation: yes.
4. **Resend Pro, $20 a month** (running list #2). The free cap blocks list growth, and the list is what makes a sponsor
   possible. My recommendation: yes.
5. **Sponsor test in February:** yes or no, decided Jan 31 from the reach number.

## 9. Rules for this plan

- Justin's main hours go to YNC and consulting sales. SnowWay asks of him stay at about 10 minutes a day.
- Claude never sends, posts or pays. Drafts and staging only; Justin presses send, release and pay.
- No paywall at launch, no fake urgency, free features never move behind Plus.
- No made-up snow numbers anywhere. Every price on a page is checked the day it's published.
- Only landed money counts toward the 10K goal.
