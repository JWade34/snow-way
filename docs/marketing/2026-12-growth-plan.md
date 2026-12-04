# SnowWay growth plan, Dec 2026 to Apr 2027

Written 2026-12-04. Goal: copy what grew Slopes and OpenSnow, and push hard ("go ham") this season.

**How to read this.** Every number has a source link, or it is marked **Estimate** or **Idea**. "Claude" means work
Claude can do in the repo or in research. "Justin" means anything that sends, posts, signs, pays or talks to a person.
Claude never contacts anyone. Pages with `guard: approval` in loop.json still need Justin's OK before content changes.

## Where we start (Dec 4, 2026)

From the team brief, not re-measured here:
- About 1,125 Google clicks and 640 ChatGPT visits in 28 days.
- About 30 email subscribers and about 150 monthly app users.
- Income: Stay22 lodging and Amazon affiliate links. A $19 web Founding membership (Stripe) is live at
  `/founding-member` as of Dec 4, and a dated lodging page `/resorts/:slug/stay` backs alert and email links. A fuller Pro tier is planned for Oct 2027.
- Already done (see `docs/app-store-growth-plan.md`): App Launch and two New Content featuring nominations, Christmas
  and MLK In-App Events approved, custom product pages for Ikon, Epic and Crews, campaign tokens on every app link.
- Already built: crew share images (`/share/crew/:token.png`, `/og/crews/:token.png`), resort share images
  (`/share/resorts/:id.png`), social cards (`/social/report.png` and others), embeds and a widget (`/widget`,
  `/embed/powder-rankings`, `/embed/resorts/:id`), and a "SnowWay vs OpenSnow" page (`/snowway-vs-opensnow`).

So the job this season is less "build new things" and more "put what exists in front of more people, every week".

## What the winners did (the evidence)

**Slopes** (GPS tracker, indie):
- Took about 9 years to reach $1M ARR. Growth came from Apple featuring (Apple Design Award 2022), shareable stat
  cards, word of mouth, and an Indy Pass partnership.
  Sources: [Slopefillers interview](https://www.slopefillers.com/slopes-ski-tracking-app-curtis-herbert/),
  [RevenueCat case study](https://www.revenuecat.com/blog/growth/slopes-from-indie-side-hustle-to-1m-in-arr-and-an-apple-design-award).
- The Indy Pass deal: "Every Indy Pass comes with free access to Slopes Premium for 2 of your riding days."
  ([Slopes partner page](https://getslopes.com/partners/indypass)). It started in the 2021-22 season
  ([SnowBrains](https://snowbrains.com/indy-pass-partners-with-leading-tracking-app-slopes/)).

**OpenSnow** (forecasts, subscription):
- Grew on trusted local forecasters who write a "Daily Snow" for their region, plus convenience features.
  Mid-seven-figure revenue, about 80% from subscriptions, and about half of winter users also use it in summer.
  Sources: [ColoradoBiz](https://coloradobiz.com/opensnow-joel-gratz-ai-weather-forecasting/),
  [BusinessDen, 2026-04-03](https://businessden.com/2026/04/03/despite-brutal-conditions-opensnow-posts-banner-season/).
- Price today: Base $49.99 a year, Premium $99.99 a year (`db/ski_apps.yml`, sourced to opensnow.com/subscription,
  checked 2026-11-30). That price is our opening. SnowWay's 7 and 14-day forecasts and alerts are free.

**What that means for us.** The two growth engines that fit SnowWay are (1) people sharing a SnowWay picture into a
group chat or feed, and (2) trusted local voices pointing at SnowWay. Apple featuring is a lottery ticket worth
buying every month because it is free. Paid ads are not in this plan.

## Search demand we can see (DataForSEO, US, Google Ads volumes)

Pulled 2026-12-04 with DataForSEO `kw_data_google_ads_search_volume` (location United States, language en).
"Avg" is the 12-month average. "Peak" is the highest month from Nov 2025 to Oct 2026.

| Keyword | Avg / month | Peak month | What it tells us |
|---|---|---|---|
| snow forecast | 60,500 | 301,000 (Jan 2026) | Huge, generic, hard. January is the giant month. |
| opensnow | 22,200 | 60,500 (Dec 2025, Feb 2026) | Brand demand. We can't rank for the brand, but people searching it are our exact audience. |
| colorado snow forecast | 8,100 | 27,100 (Oct 2026) | Biggest regional term. |
| tahoe snow forecast | 6,600 | 27,100 (Dec 2025) | Tahoe peaks in December. |
| ski conditions | 3,600 | 22,200 (Feb 2026) | February peak. |
| chris tomer | 2,900 | 8,100 (Feb 2026) | One independent forecaster pulls this much brand search. Proof that forecaster partners have real audiences. |
| mammoth snow forecast | 2,900 | 9,900 (Dec 2025) | |
| where is it snowing | 2,400 | 6,600 (Dec 2025, Jan 2026) | We have `/where-is-it-snowing`. |
| utah snow forecast | 2,400 | 6,600 (Dec to Feb) | |
| opensnow colorado | 2,400 | 6,600 | OpenSnow's regional pages are what people want. |
| opensnow tahoe | 1,900 | 6,600 | Same. |
| ski app | 1,900 | 5,400 (Dec 2025, Jan 2026) | |
| jackson hole snow forecast | 1,300 | 5,400 (Feb 2026) | |
| slopes app | 1,000 | 2,400 | |
| powderchasers | 1,000 | 2,900 | Independent forecaster brand. |
| washington snow forecast | 880 | 3,600 (Dec 2025) | |
| vermont snow forecast | 720 | 2,900 (Jan 2026) | |
| wasatch weather weenies | 720 | 1,900 | Independent forecaster brand (University of Utah blog). |
| powder day | 390 | 720 | |
| opensnow app | 320 | 880 | |
| ski resorts with most snow | 260 | 880 | |
| ski snow forecast | 210 | 590 | |
| ski resort snow forecast | 210 | 590 | |
| best ski app | 170 | 590 | We have `/best-ski-apps`. |
| snow forecast app | 140 | 390 | |
| ski trip planner | 140 | 260 | |
| best snow forecast app | 90 | 320 | |
| snow forecast for ski resorts | 90 | 260 | |
| opensnow subscription | 70 | 210 | Price-shoppers. |
| snow report app | 70 | 320 | |
| is opensnow worth it | 30 | 50 | Small but perfect intent. |
| powder alerts | 30 | 70 | |
| free ski app | 30 | 140 | |
| opensnow alternative | 20 | 50 | Small. |
| opensnow free | 20 | 40 | Small. |
| free snow forecast app | 10 | 10 | Tiny. |

No volume returned for: "opensnow vs", "opensnow review", "opensnow cost", "ikon pass snow forecast",
"epic pass snow forecast", "most snow ski resorts this week".

**Takeaway.** "OpenSnow alternative" style terms are small (under 100 a month combined). They are still worth one
strong page because the intent is perfect and AI answers pull from these pages. The real volume is in regional
forecast terms (Colorado, Tahoe, Utah, Mammoth, Jackson) and in "snow forecast" in January. Forecaster names
(Chris Tomer 2,900, Powderchasers 1,000, Wasatch Weather Weenies 720) show that local voices carry big audiences.

---

## Channels, ranked by expected impact this season

Each channel lists: why it works, actions, who, cost, and the metric to watch.

### 1. Shareable cards and share loops (highest impact)

**Why it works.** Slopes grew on shareable stat cards and word of mouth (sources above). SnowWay's version is the
group chat: one person shares "where can our crew ski this weekend" and 4 to 8 friends see SnowWay. Crews and share
images already exist, so the cost is small and every share is free reach.

**What to make shareable (in order).**
1. **Crew results card.** "Our crew: Ikon + Epic + Indy. Best bet Saturday: Alta, 14 in." Already exists as the crew
   share image. Action: make "Share to group chat" the main button on every crew page and after every crew is made.
2. **Storm call card.** One square image per named storm: "Biggest 72-hour totals coming: 1. X 22 in, 2. Y 18 in..."
   with a date and "snowway.app". Made from the existing ranking data. Post on storm days.
3. **Weekly powder ranking card.** Top 5 resorts for the weekend, one per region (Colorado, Utah, Tahoe, PNW,
   Northeast). Thursday, alongside the powder report email.
4. **"I called it" card (Idea).** After a storm, a before and after: "Forecast Monday: 16 in. Reported Friday: 19 in."
   Only from real recorded forecasts and real resort reports (never invented).
5. **Pass card (Idea).** "Your Ikon pass this week: best 3 resorts." Works with the existing pass filters.

**Loops.**
- Every card carries a short URL with `?utm_source=share&utm_campaign=<card>` so PostHog shows which card pulls.
- The landing page for a shared card shows the same ranking live plus one ask: "Get a free alert when it dumps here."
- Crew members who open a crew link get "Add your pass" first, then "Start your own crew". Each new crew is a new
  sender.
- In the app, a share sheet on the ranking screen and on a powder alert (the moment people are most excited).

**Who.** Claude: build the storm and weekly cards (extend `og_images#social`), share buttons, UTM tags, the crew-page
button change, run the UX gate and tests. Justin: post cards on storm days, and send crews to his own friends.
**Cost.** $0. **Metric.** Shares per week (button clicks), visits with `utm_source=share`, new crews per week, and
signups from shared landings.

### 2. Local forecaster partnerships

**Why it works.** OpenSnow's core growth engine is trusted local forecasters (sources above). We can't hire a staff
of writers, but we can partner with the independent ones who already have audiences. Search volume for forecaster
names is real (Chris Tomer 2,900 a month, Powderchasers 1,000, Wasatch Weather Weenies 720, DataForSEO above).

**Targets.** See `docs/outreach/2026-12-forecasters.md` (25 to 40 verified independents by region: Colorado, Utah,
Tahoe and Sierra, Pacific Northwest, Northeast, Montana, Wyoming and Idaho). OpenSnow staff are listed there as "not a
target".

**What SnowWay can offer them (pick the one that fits each person).**
1. **"Forecaster's take" slot on resort and region pages.** Their 1 to 3 sentence call for the week, with their name,
   photo and a link back. They get a dofollow link and traffic. We get a trusted human voice on a data page (good for
   readers and for AI answers that look for expert sources). Use `docs/locals-take-template.md` as the base.
2. **Free embed.** The existing powder rankings embed, filtered to their region, for their blog sidebar.
3. **Data for their posts.** A region table (72-hour and 7-day forecast totals by resort) they can quote, with a
   "data: SnowWay" credit.
4. **Revenue share (Idea).** A Stay22 lodging link with their own tracking on their region's resort pages. Check the
   Stay22 terms before offering a split. No promise until the terms allow it.
5. **Founding member perk (Idea).** Free Founding membership for the forecaster and a code for their readers.

**Rules.** Never ask them to stop working with anyone. Never present their words as ours. Get written OK before
showing their take on a page. No partnership with OpenSnow staff.

**Who.** Claude: keep the list, build the "forecaster's take" block and a region-filtered embed, prepare a one-page
"what you get" sheet. Justin: all outreach (no emails are drafted in this plan), calls, and approvals.
**Cost.** $0 to start. Revenue share only from affiliate income it creates. **Metric.** Partners signed (goal 5 by
Jan 15, 10 by Feb 15), referral visits from their domains, links gained, signups from partner pages.

### 3. SEO and AI answer pages (the base that keeps working)

**Why it works.** Search is where most SnowWay traffic already comes from, and the season peak is still ahead: "snow
forecast" goes from 135,000 in Dec 2025 to 301,000 in Jan 2026 (DataForSEO above).

**Actions (one at a time, through the growth loop and ChangeGuard).**
1. **Strengthen `/snowway-vs-opensnow`.** Add short answers for "Is OpenSnow worth it?", "Is OpenSnow free?" and
   "What does OpenSnow cost?" with the sourced prices from `db/ski_apps.yml` and the date checked. Fair, no attacks.
   Combined volume is small (about 140 a month for "opensnow subscription", "is opensnow worth it", "opensnow free",
   "opensnow price", "opensnow alternative"), but the intent is perfect and AI engines quote comparison pages.
2. **`/best-ski-apps`** targets "ski app" (1,900), "best ski app" (170), "snow forecast app" (140), "best snow forecast
   app" (90), "snow report app" (70), "free ski app" (30). Make sure the page answers "best free snow forecast app"
   in its first two sentences and lists Slopes honestly (it is a tracker, not a forecaster).
3. **Regional forecast pages.** The volume is here: Colorado 8,100, Tahoe 6,600, Mammoth 2,900, Utah 2,400, Jackson
   Hole 1,300, Washington 880, Vermont 720. Check loop.json for where we rank. Improve the matching region page
   (answer-first line, this week's top 5 table, updated time, forecaster's take once we have one) before making new
   pages. Note the existing weekend pages only cover colorado, utah, lake-tahoe, new-england and pacific-northwest.
4. **`/where-is-it-snowing`** (2,400, peaks 6,600 in Dec and Jan). Keep it fresh every 6 hours and give it a dated
   "Updated" line and a short summary sentence that AI engines can quote.
5. **AI answers.** Run the monthly citation check (`docs/geo-checks/`) with the questions "best free snow forecast
   app", "OpenSnow alternative", "where is it snowing most this week". Fix gaps per the growth loop step 3.

**Who.** Claude, through the weekly loop and daily content routine. Justin approves `guard: approval` pages.
**Cost.** $0. **Metric.** Google clicks (goal: double from about 1,125 per 28 days by end of January, **Estimate**),
ChatGPT visits, rank for the regional terms above.

### 4. Apple featuring (cheap lottery ticket, buy one every month)

**Why it works.** Apple featuring and the 2022 Apple Design Award were a big part of Slopes' growth (sources above).

**How it works.**
- Submit in App Store Connect under Nominations. Types: App Launch, App Enhancements, New Content. Attach an In-App
  Event when there is one. Apple asks for at least 3 weeks lead time in App Store Connect
  ([nominate help](https://developer.apple.com/help/app-store-connect/manage-featuring-nominations/nominate-your-app-for-featuring/)).
- Apple's featuring page asks for "a minimum of two weeks notice" and suggests "up to three months in advance" for
  wider consideration ([Getting featured](https://developer.apple.com/app-store/getting-featured/)).
- What editors look at: user experience, UI design, innovation, uniqueness, accessibility, localization, and the
  product page ([Getting featured](https://developer.apple.com/app-store/getting-featured/); also listed in
  `docs/app-store-growth-plan.md` section 6).

**Already done.** App Launch nomination (Dec 1), Christmas Week Powder Watch and MLK Weekend Powder Watch New Content
nominations with events attached.

**Next.**
- Presidents' Day Powder Watch event and nomination by Jan 15 (already in `docs/app-store-growth-plan.md`).
- Spring Break Powder Watch event and nomination by Feb 8 (3 weeks before Mar 1).
- **App Enhancements nomination** for the next real feature (for example crews in the app, or a Watch or widget
  update). Pitch the Apple tech story: widgets, Siri, Watch, Live Activity if added, no account needed.
- **Accessibility pass first (Idea).** Editors list accessibility. Check Dynamic Type and VoiceOver before claiming it.
- **Summer angle (Idea).** OpenSnow keeps about half its users in summer (BusinessDen above). Bike parks are live on
  snowway.app. A summer nomination in May is a second ticket.

**Who.** Claude: write nomination text, event copy and art briefs. Justin: submit in App Store Connect.
**Cost.** $0. **Metric.** App Store impressions and first-time downloads (App Store Connect Analytics), featured or not.

### 5. Pass and resort partnerships (the Indy Pass play)

**Note (checked 12/4):** Indy Pass's own shop page now lists "Free OpenSnow Premium through Jan. 31, 2027" and no longer mentions Slopes ([indyskipass.com/shop](https://www.indyskipass.com/shop)). So Indy itself is taken this season; pitch other passes (Mountain Collective, Power Pass, regional and college passes) and resorts instead, and pitch Indy for 2027-28.

**Why it works.** Slopes got into every Indy Pass purchase with "2 of your riding days" of Premium
([Slopes partner page](https://getslopes.com/partners/indypass)). A pass company puts the app in front of every
buyer at no cost to the app maker.

**Targets, best fit first (Idea).**
1. **Indy Pass (2027-28, not now).** Indy is with OpenSnow this season (note above). Indies have no big app of their own. SnowWay already filters by Indy. Offer: an Indy-only powder
   ranking page and alert ("Indy resorts getting the most snow"), co-branded, free to their passholders. The Slopes
   deal shows they do app partnerships.
2. **Mountain Collective and small regional passes (Idea).** Same offer.
3. **Small independent resorts.** Resort-page embed of their own 7-day forecast and a "powder alert for this resort"
   signup link. They get a free forecast widget. We get a link and signups.
4. **Not Epic or Ikon now.** Too big to pitch this season. Revisit when there are real numbers.

**What we can give a pass right now.** A free powder alert for "your pass only", crew support for their pass, and a
founding-member code for their newsletter readers. After Pro launches (Oct 2027), a "2 free months of Pro" perk,
which is the direct copy of the Slopes deal.

**Who.** Claude: a one-page partner sheet with real SnowWay numbers, an Indy landing page. Justin: the contact.
**Cost.** $0. **Metric.** Partners signed, visits from partner links, signups tagged to the partner.

### 6. Email list growth

**Why it works.** Email is the only channel we own. 30 subscribers is the weakest number on the board. OpenSnow's
revenue is about 80% subscriptions (sources above), so a list is also the future paid funnel.

**Actions.**
1. **One clear offer per page type.** Resort page: "Alert me when [resort] gets 6+ inches." Region page: "Thursday
   powder report for [region]." Crew page: "Tell the whole crew when it dumps." The alert ask converts better than
   "subscribe to newsletter" (**Judgment**).
2. **Every shared card landing page has the alert signup** (channel 1).
3. **Lead magnets already built:** `/powder-calendar` and `/ski-trip-planner`. Link them from the matching
   high-traffic pages through the loop's conversion step.
4. **Forecaster and partner pages** each get a tagged signup so we see which partner sends subscribers.
5. **Send the welcome note** (already in `docs/JUSTIN_TODO.md`) before any promotion.
6. **Upgrade Resend** before the list grows. The free plan's 100-a-day cap is already near full on Thursdays
   (`docs/JUSTIN_TODO.md`). This blocks growth.

**Who.** Claude: page changes through the growth loop. Justin: Resend upgrade, welcome send.
**Cost.** Resend Pro $20 a month (from `docs/JUSTIN_TODO.md`). **Metric.** Subscribers (goal 500 by Feb 15 and
1,000 by Apr 1, **Estimate**), signup rate per 100 visits, Thursday open rate.

### 7. Communities: ski shops, ski clubs, college clubs, Facebook groups, subreddits

**Why it works.** Groups that plan trips together are exactly who crews are for. One club adopting crews can mean
dozens of users.

**Actions.**
- **Ski clubs.** `docs/outreach/2026-11-backlink-campaign.md` already lists ski clubs that travel to target resorts.
  Offer: a free crew for the club and the embed for the club site.
- **College ski and snowboard clubs.** USCSA is the college racing body, with "11 Conferences across the country"
  ([USCSA flyer](https://www.uscsa.org/uploads/8/1/3/9/81394138/how_to_find_your_uscsa_school.pdf)). Member
  schools are listed at uscsa.org. College clubs also run big trips over MLK and spring break. Offer: a club crew
  and a "where's the snow for our trip" page.
- **Ski shops.** Shops get asked "where's it good this weekend?" daily. Offer: the free widget for their site and a
  printable QR card for the counter (**Idea**).
- **Facebook groups and subreddits.** Read each group's rules before any post. Example: the r/ski rules say
  self-promotion is not allowed except up to 10% of contributions at moderator discretion (seen on a [mirror of the
  r/ski wiki](https://axebps-redlib.hf.space/r/ski/wiki/index/rules); check the live sidebar before posting). Assume r/skiing and regional ski subs are the same or stricter until
  their sidebars are checked (**Judgment**). Justin posts as himself, discloses that he built
  SnowWay, answers questions, and shares a storm card only when it answers the thread. Never more than 1 in 10 posts
  about SnowWay.

**Who.** Claude: list groups and their rules, make club and shop materials. Justin: joins, posts and talks.
**Cost.** $0, plus printing for counter cards (**Estimate** under $50). **Metric.** Crews created from club links,
referral visits from reddit.com and facebook.com.

### 8. Short video (TikTok, Reels, Shorts): storm calls

**Why it works.** Storm days are when skiers are most excited and most likely to share. A 20 to 30 second "where the
snow is going this weekend" clip is a storm call card that moves. `docs/social/build-in-public.md` already sets up
Justin's accounts and a storm-day slot.

**Format (Idea).**
- Hook in the first second: "Three resorts are getting over a foot this weekend."
- Screen recording of the SnowWay ranking, zoomed to the top 3, with the totals on screen.
- End with "Free on snowway.app and the App Store." No music needing a license beyond the platform library.
- Post on @snowway.app and repost from Justin's accounts. Same clip on TikTok, Reels and Shorts.
- On-mountain follow-up when Justin skis a storm: "The site said 14. Here's what it looked like."

**Cadence.** Every named storm plus one Thursday "weekend forecast" clip. About 2 a week in Jan and Feb.

**Who.** Claude: a script and the card images for each storm, pulled from live data. Justin: record, post.
**Cost.** $0. **Metric.** Views, profile clicks, visits with `utm_source=tiktok|instagram|youtube`.

### 9. PR: ski-town press and data studies

**Why it works.** Data stories earn links, and links lift every page. The backlink campaign already has press lists
and rounds 1 to 4 sent (`docs/outreach/`).

**Actions.**
- One data study a week through the growth loop (`docs/growth/data-studies.md`). Time them to the news: white
  Christmas odds (already shipping), "snowiest MLK weekends", "Presidents' Day powder odds", "spring break snow odds by
  resort", "biggest storms of the season so far" (March).
- For each study, a short pitch list of ski-town papers in the regions the study covers (Summit Daily, Park Record,
  Tahoe Daily Tribune and others already in `docs/outreach/`). Justin sends.
- Offer forecaster partners the study data first. They get a story, we get a citation.

**Who.** Claude: studies, charts and pitch lists. Justin: sends and follows up.
**Cost.** $0. **Metric.** Links gained (referring domains), press mentions, referral visits.

---

## Week-by-week calendar, Dec 7 2026 to Apr 26 2027

Search peaks from DataForSEO: Tahoe and "where is it snowing" peak in December, "snow forecast" peaks in January,
"ski conditions" and Jackson Hole peak in February.

| Week of | Ski moment | Main pushes |
|---|---|---|
| Dec 7 | Early season, Tahoe search peak month | Ship storm card and weekly ranking card. Crew "share to group chat" button. Forecaster outreach round 1 (Colorado, Utah). Resend upgrade. White Christmas pitch follow-ups (Dec 9 to 10). |
| Dec 14 | Holiday trip planning | Christmas Week Powder Watch event live (Dec 19). Holiday storm card. Forecaster round 2 (Tahoe, PNW). First "forecaster's take" live if one partner says yes. |
| Dec 21 | Christmas week | Storm cards daily if a storm hits. Short video for any storm. Light outreach (people are away). |
| Dec 28 | New Year's week | Rotate promo text to MLK (Jan 4). Data study: "Snowiest start to the season so far". |
| Jan 4 | "Snow forecast" search peak month | MLK event promo running. Forecaster round 3 (Northeast, Montana, Wyoming). College club outreach for MLK trips. |
| Jan 11 | MLK planning week | MLK powder odds card and study. Presidents' Day event and nomination by Jan 15. Pass partner pitch (Mountain Collective, regional passes). |
| Jan 18 | MLK weekend (Mon Jan 18) | Storm cards and video. Measure crew shares over the weekend. |
| Jan 25 | Mid-season | Review partner results. Double down on the best-performing card. Subscriber goal check. |
| Feb 1 | Presidents' Day planning | Spring Break nomination by Feb 8. Presidents' Day study and card. |
| Feb 8 | Presidents' Day lead-up | Northeast push (Presidents' week is a big Northeast school vacation week, **Judgment**). Vermont and Northeast forecaster takes. |
| Feb 15 | Presidents' Day (Mon Feb 15) | Storm cards and video. Mid-season press pitch: "Biggest storms so far". |
| Feb 22 | Late February, "ski conditions" peak month | Spring break study ("spring break snow odds"). College clubs for spring break trips. |
| Mar 1 | Spring break starts for many schools | Spring Break Powder Watch event live. Spring header and search asset in App Store. |
| Mar 8 | Spring break | Weekly cards. Spring storms. Founding member push to the list. |
| Mar 15 | Spring break | Same. Plan a summer nomination (bike parks) for May. |
| Mar 22 | Spring break, Easter week (Easter is Mar 28) | Easter weekend card. |
| Mar 29 | Late spring | "Who's still open" page and card. Season recap study draft. |
| Apr 5 | Closing season | Season recap: "How SnowWay's calls did" (only from recorded data). Pitch to press and partners. |
| Apr 12 | Closings | Thank partners. Ask each for a quote for next season. |
| Apr 19 | Last turns | Season numbers post (build in public). |
| Apr 26 | Off-season start | Write the 2027-28 plan from what worked. Summer bike park push begins. |

## First 7 days (Dec 4 to Dec 11)

1. **Justin:** upgrade Resend to Pro and send the welcome note. Both block list growth.
2. **Claude:** build the storm card and the weekly top-5 ranking card from `og_images#social`, with UTM tags. UX gate
   and tests.
3. **Claude:** make "Share to group chat" the main action on crew pages and after a crew is created. UX gate and tests.
4. **Claude:** add short "Is OpenSnow worth it / free / cost" answers to `/snowway-vs-opensnow` with sourced prices
   (check its `guard` first).
5. **Justin:** pick 5 forecasters from `docs/outreach/2026-12-forecasters.md` (Colorado and Utah first) and reach out.
6. **Claude:** build the "forecaster's take" block so it is ready when the first partner says yes.
7. **Justin:** post the first storm card and a 20-second storm video on the next storm day.

## Top 10 actions by expected impact this season

1. Storm and weekly ranking share cards, posted every storm and every Thursday.
2. Crew "share to group chat" as the main action, plus the crew landing signup.
3. Forecaster partnerships with a "forecaster's take" slot (goal 5 by Jan 15).
4. Regional forecast pages tuned for Colorado, Tahoe, Utah, Mammoth and Jackson Hole before the January peak.
5. Resend upgrade plus resort-specific "alert me" signups on every resort page.
6. Pass partnership pitch (copy of the Slopes deal) to Mountain Collective and regional passes. Indy is with OpenSnow through Jan 31, 2027, so pitch Indy for 2027-28.
7. Apple featuring nominations every month (Presidents' Day by Jan 15, Spring Break by Feb 8, an App Enhancements one).
8. Short storm-call videos on TikTok, Reels and Shorts.
9. Weekly data studies timed to MLK, Presidents' Day and spring break, pitched to ski-town press.
10. College ski clubs, ski clubs and shops: free crews, widget and counter cards.

## Weekly scoreboard (add to the Monday growth email)

Google clicks, ChatGPT visits, email subscribers, new crews, share-button clicks, `utm_source=share` visits, partner
referral visits, App Store first-time downloads, affiliate clicks, founding members sold.
