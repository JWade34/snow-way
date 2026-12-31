**Correction 12/31:** the ChatGPT ad was logged as live since 12/16, but Justin doesn't think it was turned on and no visit carries an ad tag. Treat every "ChatGPT ad" row below, and #38, as not launched.

# Growth opportunities

Every idea the growth lead finds, with its evidence. Status: proposed, approved, testing, kept, dropped.
Ranked by expected people added toward goals.yml per hour of Justin's time. Expected results come only from the
evidence column; "no data" means it is a capped test.

**Our own rates used below (checked 2026-12-08):**
- Outreach reply rate: 42 emails sent 12/3 to 12/5 brought 3 yes replies (Coyote Gulch posted an article about us on
  12/6, TAOX is adding us to its ski apps list, NBC Boston meteorologist Tevin Wooten wants to "figure something out")
  and 2 polite no's. About 7% yes. Source: jm Gmail.
- Website signups: 10 people in 7 days from 1,048 visitors, about 1 in 100. The powder calendar box brought 6 of the
  last 10. Source: PostHog 342148.
- Crews: 11 new crews and 14 new crew members in 7 days, but only 3 joins came from invite links (0.27 per crew).
  Source: loop.json `audience`, `scoreboard_7d`.
- App: 40 first-time iPhone downloads in the week to 12/6 with no launch push yet. Source: App Store Connect via
  loop.json.

## Proposed 2026-12-08 (first review)

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 1 | **Crew invites as the main step** | After someone starts a crew (app and web), the next screen is "Text your crew" with the trip already in the message. Remind the creator after 24 hours if nobody joined. | 11 crews but 0.27 joins per crew from links. Each crew is a group trip, so 3 to 6 friends are already planned. | If joins go from 0.27 to 1.5 per crew at 11 crews a week: about +15 people a week. More once 2.0 is live. | Claude build, 1 session. Justin: 0 min | proposed |
| 2 | **TV and local meteorologists in ski markets** | The pitch that got Tevin's yes, sent to 20 more TV meteorologists in Denver, Salt Lake, Reno and Tahoe, Seattle, Burlington, Portland ME and Boise. The offer is a free "ski forecast this weekend" graphic and page they can use on air or online. | 7% yes rate (3 of 42). Tevin replied in 3 days. | 20 pitches x 7% = 1 to 2 yes. People added per yes: no data. Measured by a utm link per station. | Claude researches and drafts. Justin: 20 min to send | proposed |
| 3 | **Launch kit for iPhone 2.0** | The day Apple approves: email the 39 subscribers, text crews, a Product Hunt launch, an AlternativeTo listing, and an r/skiing post on the next storm day (posted by Justin). | 40 downloads a week with no push (App Store). Launch results for us: no data. | Test. Measure first downloads by campaign token for 7 days after launch. | Claude drafts everything. Justin: 45 min on launch day | proposed |
| 4 | **Snowpack and water bloggers** | Like Coyote Gulch: blogs and newsletters that write about SNOTEL, snowpack and water get our "when does it snow" data studies. | Coyote Gulch: 1 of 1 posted, within a day. | 10 pitches. Yes rate unknown beyond 1 of 1, so assume the 7% outreach rate: about 1 post. Mostly links (SEO), few direct signups. | Justin: 10 min | proposed |
| 5 | **Powder calendar box on the pages ChatGPT sends people to** | Put the signup box that converts best (the powder calendar) high on the 10 pages with the most ChatGPT visits. | ChatGPT sent 848 visits in 28 days. The top 10 landing pages got about 200 of them (loop.json `ai.top_pages_28d`). The calendar box brought 6 of the last 10 signups. | 200 visits a month x 1 to 3% = 2 to 6 signups a month. Small, but free and permanent. | Claude, via focus.md. Justin: 0 min (approval only on winner pages) | proposed |
| 6 | **College and university ski clubs** | Free club crew (everyone's pass, trip planning, the club's ski days) plus a year of Plus for the club officers. GoMarketMe's match list surfaced KU Ski/Snowboard Club. Start with 15 clubs that run MLK trips. | No data for clubs. | Test: 15 pitches, measured by club crew sign-ups by 12/31. One club crew is about 20 to 60 members (no data for us; club sizes vary). | Claude drafts. Justin: 15 min. Plus codes need 2.1 | folded into #16 (12/10) |
| 7 | **Paid installs, small test** | Apple Search Ads on "ski app", "snow forecast app" and "ski tracker" (people already searching the App Store), instead of Meta first. | US Meta app installs, all industries: $10.68 each in Nov 2026 ([Superads, US cost per app install](https://www.superads.ai/facebook-ads-costs/cost-per-app-install/united-states)). Apple Ads costs by category: [AppTweak Apple Ads benchmarks 2026](https://www.apptweak.com/en/aso-blog/apple-ads-benchmarks) (read the Weather and Sports rows before setup). "ski app" gets 1,900 Google searches a month (DataForSEO, 12/4). | $300 at $10.68 = about 28 installs on Meta. Apple Ads may cost less per install; check AppTweak's category rows first. Correction: my 12/8 chat estimate of $1 to $3 per install had no source and was too low. | $300 cap, 10 days, stop at day 5 if over $10 per install. Justin: 30 min setup | proposed |
| 8 | **GoMarketMe creator program** | Creators earn 10% of Plus sales they drive. | Plus is $14.99 a year, so a creator earns about $1.50 per sale. No data on creator results. Probably needs their SDK in the app (not verified). | Low. Use their free match list as leads for #6 and #2 instead. | Free to browse | proposed: browse only |

## Proposed 2026-12-08 (afternoon, same review)

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 9 | **Powder calendar box high on all 84 "best time to ski" pages** | One template (`resorts/best_time`) serves 84 resort pages. The calendar box sits near the bottom, after trip deals. Move it right after the short answer. Same idea as #5, but one change covers 84 pages. | loop.json 12/8: the 84 `/resorts/*/best-time-to-ski` pages had 27,109 Google impressions, 283 clicks and **0 signups**. Site average is 3.15 signups per 100 clicks (loop.json `conversion.site`). The calendar box brought 6 of the last 10 signups (PostHog). Most of these pages are `guard: auto`. | 283 clicks x 1 to 3 per 100 = 3 to 8 signups per loop window, from one template change. Clicks rise through January (search demand peaks Dec to Feb). | Claude, via focus.md. Justin: 0 min | proposed |
| 10 | **Storm-day pitch to Pacific Northwest news and forecasters** | When a big PNW storm lines up (like this week), pitch Seattle, Portland and Bellingham TV weather and local news with the pass pages (Snoqualmie, Stevens, White, Government Camp) and the resort pages for Baker, Hood and Timberline, the day before the storm. Same pitch that got Tevin's yes, tied to the storm in the news that day. | Google, December 2025 searches (DataForSEO 12/8): "stevens pass weather" 49,500, "mt baker snow forecast" 5,400, "mt hood snow forecast" 3,600, "timberline snow forecast" 2,400. We rank on page 2 to 4 for these resorts (loop.json: /resorts/mt-baker position 32.9, /resorts/timberline 19.6), so search won't bring us that storm traffic yet. Outreach yes rate 7% (3 of 42). | 15 pitches x 7% = about 1 yes. People added per yes: no data. Test: 15 pitches on the next PNW storm, utm per outlet, decide 7 days after. Stop if 0 replies. | Claude researches and drafts. Justin: 15 min to send | proposed |
| 11 | **App Store In-App Events** | Free event cards on the App Store: "Powder alert season", "MLK weekend ski forecast", "Presidents' Day powder". Apple shows events on the product page and in App Store search results, and editors can pick them for the Today tab. Up to 10 published at once. Pairs with the Presidents' Day featuring nomination (due Jan 15). | Apple: [In-App Events](https://developer.apple.com/app-store/in-app-events/) and [App Store Connect Help](https://developer.apple.com/help/app-store-connect/offer-in-app-events/overview-of-in-app-events). Our base: 40 first-time downloads a week with no push (App Store via loop.json). Event results for us: no data. | Test: 2 events (MLK weekend and a storm-alerts event), measure App Store impressions and first downloads by event in App Store Connect for 14 days. Keep if downloads per week rise above 40. Cost is only time. | Claude drafts event names, text and images. Justin: 20 min in App Store Connect. Needs the live app version (1.0.3 is live; 2.0 is in review) | proposed |
| 12 | **Hut systems and avalanche schools as widget hosts** | Backcountry huts, yurts and avalanche schools send guests over passes and often run broken or generic weather boxes. Our pass pages and the widget fill that spot. First two are ready to paste (docs/outreach/2026-12-pass-widget-outreach.md). Next: other hut and yurt systems near our pass pages. | Shrine Mountain Inn's weather page is broken right now ("Sorry we couldn't get the current weather", checked 12/8). Silverton Avalanche School's weather page links only NWS and COtrip. Earlier backcountry-type yes: Coyote Gulch posted within a day (1 of 1). | Links for SEO more than signups. 10 pitches x 7% = about 1 embed or link. Signups per embed: no data. | Claude drafts. Justin: 10 min | proposed |

Checked 12/8 and left out: an "OpenSnow alternative" listing push. DataForSEO shows no measurable Google volume for "opensnow alternative" or "apps like opensnow", so it stays a directory task (docs/outreach/2026-12-directory-kit.md), not a growth bet.

## Proposed 2026-12-10 (Thursday review)

Scouted 5. Four are proposals; one was checked and dropped.

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 13 | **White Christmas pitch to TV meteorologists and local news (sharper #2)** | Send #2's TV list a timely hook between 12/14 and 12/17: our 16 years of measured Christmas snow at 59 western ski resorts, by region, with a free graphic and the page. TV weather runs "will it be a white Christmas" segments that week. Same offer that got Tevin's yes, with a reason to run it now. | Google US searches (DataForSEO, 12/10): "will it snow on christmas" 14,800 in Dec 2025 vs 720 in Jan 2026; "white christmas odds" 2,900 in Dec 2025. Our page: https://snowway.app/white-christmas-odds (Pacific Northwest 81% of Christmases with 24"+ on the ground, Colorado 62%; 48 of 54 stations had snow every Christmas 2010-2025). It already sits at position 5.8 (loop.json). Outreach yes rate 7% (3 of 42). | 20 pitches x 7% = 1 to 2 yes. People per yes: no data. Test: 20 pitches out by 12/15, utm per station, decide 12/28. Stop if 0 replies by 12/21. | Claude finds and drafts 20. Justin: 15 min to send | approved 12/10. 5 of 20 drafted 12/11 (Seattle, Portland, Spokane, Boise, Bozeman TV; list in docs/outreach/2026-12-white-christmas-tv.md), send 12/14 |
| 14 | **"Now on Android" in the welcome note** | Add two lines to the welcome note (still unsent) saying the Android app is live with crews, the tracker and powder alerts. One email reaches everyone on the list. | 39 email subscribers (loop.json). Android 2.0 went live 12/9; PostHog shows 20 visits from the Android app in 3 days and 8 crew joins on 12/9 against 1 in the 3 days before. Our email open rate: no data yet (tracking set up 12/4, no send since). | Test. Installs from one email to 39 people: at most a few. Worth it because the welcome note is already waiting on Resend Pro, so the extra cost is zero. | Claude edits the note text. Justin: 0 extra min (needs Resend Pro first) | proposed |
| 15 | **DailyStoke: say no to the EUR500 paid feature** | DailyStoke (the "best weather apps for skiing" list) replied 12/10. They like SnowWay but only do paid features, EUR500 upfront. Reply no to paid, answer their question on how the forecast works, and leave the door open for a free mention. | Their reply (jm Gmail, 12/10). Our 7 earned wins came free. Google treats paid links that aren't marked sponsored as link spam: [Google Search spam policies](https://developers.google.com/search/docs/essentials/spam-policies#link-spam). Signups from one review page: no data. | Paying: EUR500 for an unknown number of visits and a link Google may ignore. Free route: 0 cost, small chance of a mention. | Reply drafted in jm Drafts. Justin: 2 min | proposed: skip paid |
| 16 | **MLK weekend club crews (sharper #6)** | Pitch 15 college and city ski clubs that run MLK weekend trips (Jan 16 to 19, 2027) a free club crew plus our MLK page, https://snowway.app/mlk-weekend-skiing. Trip leaders want one place for who's going, the forecast and passes. | "mlk weekend ski" 1,300 Google searches in Jan 2026, 720 in Dec 2025 (DataForSEO, 12/10). Crews are our fastest-growing count: crew members 16 to 28 in 2 days (loop.json). Club response rate: no data. | Test: 15 pitches by 12/18, measured by club crews made by 1/10. One club crew is 20 to 60 people (no data for us). Stop if 0 replies by 1/3. | Claude drafts. Justin: 15 min | proposed (replaces #6) |

Checked 12/10 and left out: **Google Play promotional content** (the Play version of In-App Events). New apps are not eligible, and existing apps must pass metric thresholds first ([Google Play promotional content](https://play.google.com/console/about/programs/liveopsbeta/)). Revisit in March. Also: Android-specific search ("ski app android", "ski tracker app android") gets only about 10 Google searches a month each (DataForSEO, 12/10), so no Android landing page.

## Push scorecard (review 12/10)

Every push since the growth lead started, with the number that decides it. Test windows end on the date shown.

| Push | Started | Result so far | Call |
|---|---|---|---|
| Link outreach, 42 emails | 12/3 | 3 yes (Coyote Gulch posted, TAOX adding, Tevin), 2 no, 1 paid ask (DailyStoke). Quality referring domains still 5 (checked 12/6) | **Keep.** Best yes rate we have (7%) |
| Forecaster pitches round 1 (3 emails) | 12/4 | 0 replies in 6 days | **Change:** one follow-up 12/11. Drop round 1 if quiet by 12/18 |
| Press follow-ups (Globe, 2 Hearst) | 12/5 to 12/7 | 0 replies | **Hold.** No new touch without a new reason |
| Widget pitches, 10 sent | 12/8 and 12/9 | 0 replies after 1 to 2 days | **Keep** to the 12/15 and 12/16 follow-ups. 4 more drafted 12/10 |
| Instagram storm card | 12/8 | 0 utm visits on storm-1208 and storm-1209 (PostHog). The cards weren't posted | **Change:** one post tonight. If it can't be posted, drop the daily card ask and keep only Thursday |
| Signup box on winter town pages | 12/9 | 12/16: 0 signups on 23 views in the 7 days after, 0 on 19 before (PostHog) | Keep the box (no cost). Too little traffic to judge; recheck 12/30 |
| 8 drive routes | 12/5 | 7 of 8 in search, 56 impressions, 0 clicks | Keep to the 12/14 index check |
| Snow forecast map | 12/5 | 1 of 1 in search, 22 impressions, 0 clicks | Keep to 12/14 |
| When-does-it-snow studies | 12/3 | 1 of 5 in search, 1 signup, 1 link (Coyote Gulch) | Keep. Pitch Utah and Tahoe studies after 12/14 |
| iPhone 2.0 | 12/8 | First downloads 40 to 58 in 2 days of data (to 12/8) | Keep. Launch kit (#3) still waiting on approval |
| Android 2.0 | 12/9 | 8 crew joins on launch day (PostHog). Installs not in loop.json until the Play reports bucket (~12/16) | Keep. Count Play installs in the goal once the data flows |

## Approved 2026-12-10 by Justin ("lets do all")

All open proposals (1 to 16) plus these four. Nothing here sends, posts or spends without Justin.

| # | Idea | Evidence | Expected result | Status |
|---|---|---|---|---|
| 17 | **More "things to do in winter" towns** (AI-first pages). Next towns, by Google searches/month (DataForSEO, 12/10), each with a ski area we already cover: Gatlinburg 590 (Ober), Lake Placid 590 (Whiteface), Quebec City 590 (Mont-Sainte-Anne, Le Massif), Duluth 480 (Spirit Mountain), Denver 480 (Loveland, Eldora, Winter Park), Winter Park 320, North Conway 260 (Cranmore, Attitash), Salt Lake City 260 (Alta, Snowbird, Brighton, Solitude), Pigeon Forge 260 (Ober), Bend 210 (Mt. Bachelor), Bozeman 210 (Bridger Bowl), Lake George 210 (Gore, West Mountain), Durango 170 (Purgatory), Flagstaff 170 (Arizona Snowbowl), Pagosa Springs 110 (Wolf Creek), Boone 90 (Appalachian, Sugar, Beech), Big Bear 90, Mont Tremblant 90, Whitefish 70, Leavenworth 70 (Stevens Pass). Skip: Ketchum, Killington, Sandpoint (no volume), Snowmass, Canmore, Revelstoke, Ouray (10 to 20). | 3 of the 16 town pages are in ChatGPT's top 10 landing pages (Park City 30, Breckenridge 22, Tahoe 20 visits in 28 days; loop.json `ai.top_pages_28d`). 72 ChatGPT visits across 16 pages, about 4.5 each. | 20 pages x 4.5 = about 90 ChatGPT visits a month, plus Google (combined volume about 5,000 a month, peaking Dec to Jan). | approved, building |
| 18 | **News pitch for the data studies** (white Christmas odds now, snowiest-month studies after). Outlets in our markets: Denver (Denver Post, 9News, Denver7, Colorado Sun, CPR News, Axios Denver), Salt Lake (Salt Lake Tribune, KSL, Deseret News, FOX 13, Axios Salt Lake City), Tahoe and Reno (SFGate, Tahoe Daily Tribune, KOLO 8, Reno Gazette-Journal), Pacific Northwest (Seattle Times, KING 5, KOMO, The Oregonian, KGW), New England (Boston Globe, WMUR, VTDigger, Burlington Free Press, Portland Press Herald, Axios Boston; not NBC Boston, Tevin's thread is open), ski towns (Summit Daily, Vail Daily, Aspen Times, Park Record, Jackson Hole News&Guide). | 5 quality linking domains of 75 (loop.json `backlinks`, 12/6). Outreach yes rate 7% (3 of 42). Coyote Gulch posted a study within a day. | 40 pitches x 7% = about 3 links from news sites. Merges with #13. | approved, drafting by 12/14 |
| 19 | **Bing visibility check** | 404 Bing impressions vs 259,073 Google in 28 days (loop.json `totals`). Copilot uses Bing; ChatGPT search partly does. | No estimate until the cause is known (not indexed, crawl limits, or a broken stats feed). | approved, diagnosing |
| 20 | **Title and snippet tests on near-page-1 pages**, released from the measurement lock early: /guides/best-ski-brands (18,148 impressions, position 5.6, 24 clicks), /guides/best-snowboard-brands (12,640, 8.5, 38), /ski-size-chart (10,264, 11.0, 32), /guides/all-inclusive-ski-resorts, /epic-pass-price, /ikon-pass-price, /ikon-pass-resorts, /best-places-to-ski-in-february, /ski-pass-blackout-dates. | Pages at positions 4 to 10: 108,103 impressions, 734 clicks (0.68%). | 0.68% to 1.5% = about 880 more clicks in 28 days. Test, 14 days per page. | approved |

## Kept / dropped
- Dropped 12/10: Google Play promotional content (not eligible yet).
- #6 (college clubs) folded into #16 (MLK club crews).

## Push scorecard (Monday review 12/14)

Checkpoint 1: 121 of 200 (missed by 79). 24 people added in 6 days, about 4 a day. 1,000 by 12/31 now needs 52 a day.
Sources: loop.json 05:30 MT 12/14, PostHog 342148, jm Gmail.

| Push | Started | Result (the number that decides it) | Call |
|---|---|---|---|
| **Google search (all pages)** | ongoing | PostHog Google visitors: 46 (12/9) to 1 (12/13). Search Console clicks 220 last 7 days vs 428 before. Not on Google for "snowway.app" (DataForSEO live, 12/14) | **Incident.** focus.md #0. Everything Google-based waits on the cause |
| ChatGPT | ongoing | 1,141 referrals in 28 days (848 on 12/8, +35%). Now our biggest steady source | **Keep and lean in.** #5 boxes, #25 |
| AI citations | 12/6 | 12/13 check: 27 of 324 answers cite us (8%). Perplexity 17 of 54, ChatGPT 7, Claude 3, Gemini, AI Mode and AI Overviews 0 | Keep. Google's engines at 0 fits #0 |
| Link outreach, 42 emails | 12/3 | Quality domains 5 to 6 (coyotegulch.blog). 3 yes of 42 | **Keep** |
| Forecaster round 1 (3) | 12/4 | Josh Fox yes, take live on /resorts/mad-river-glen. Steve warm. Errol quiet | **Keep.** Drop Errol 12/18 if quiet |
| Widget pitches (19 sent) | 12/8 to 12/10 | 0 replies after 4 to 6 days | **Change:** one follow-up each 12/15 to 12/17, then drop the lane if 0 replies by 12/23 |
| White Christmas TV (#13, 14 sent) | 12/11 | 0 replies in 3 days | Keep to the 12/18 follow-up. Stop rule 12/21 |
| Storm totals pitches (13 sent) | 12/12 to 12/13 | 0 replies. 1 bounce (Loren Benoit, Wenatchee World) | Keep: one storm, one email. Fix the bounce before the next PNW storm |
| Press, daily (Globe proof, 10 sent) | 12/13 | 0 replies in 1 day | **Keep.** Links matter more now that Google dropped us |
| App lists and rental widgets (9 sent) | 12/12 | 0 replies. SnowSlang back 12/14 | Follow-up 12/19 |
| Instagram tip and storm cards | 12/8 | 0 visits on any tip or storm campaign in 10 days (PostHog utm). 1 visit from "ig" | **Drop the daily card ask.** Thursday weekend card only, until a post shows a visit |
| Signup box on winter town pages | 12/9 | 12/16: 0 signups on 23 views in the 7 days after, 0 on 19 before (PostHog) | Keep the box (no cost). Too little traffic to judge; recheck 12/30 |
| 8 drive routes | 12/5 | 7 of 8 in search, 361 impressions, 1 click | **Drop** more route pages for now. Keep the 8 |
| Snow forecast map | 12/5 | 31 impressions, 0 clicks | Hold |
| Snow timing studies | 12/3 | 1 of 5 in search, 1 signup, 1 link | Keep, as pitch material |
| Crews | 12/8 | 35 new crews in 7 days, 21 of them in one server-side hour (unverified). 0 joins from invite links. PostHog `crew_joined`: 0 since 12/10 | **Change:** #1 invite step is the fix. Count crews without the burst until it's checked |
| iPhone | 12/8 | 20 first downloads in 7 days (App Store data through 12/11) | Keep. Product Hunt 12/16 |
| Bing (#19) | 12/10 | Submit fixed (sent 45, 12/14). 773 pages indexed, 3,015 impressions in 28 days (404 on 12/8) | **Keep.** Our backup search engine right now |
| Title tests (#20) | 12/7 | Measure 1/7 | Hold |

## Proposed 2026-12-14 (Monday review)

Scouted 7. Five are proposals; two were checked and left out.

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 21 | **Answer ski and travel requests on Qwoted** | Justin's Qwoted profile went live 12/14. Each day the growth lead reads the Qwoted digest in jm, picks requests about skiing, winter travel, weather or travel tech, and drafts a short answer with one SnowWay number. Justin pastes it in Qwoted. First one: Forbes, "Travel Pros Share Their Predictions for 2027", due 12/19 3:26pm CT (asks for travel technology specialists). | Qwoted digest 12/13 (jm Gmail): 1,016 open requests, 1 of 9 in that email fits us (Forbes travel). A quote in Forbes usually carries a link or brand mention. Our win rate on Qwoted: no data. | Test: answer every fitting request through 1/10. Measure placements and referring domains. Stop if 0 placements from 8 answers. | Free. Claude drafts. Justin: 5 min per answer | proposed |
| 22 | **Featured.com expert answers** | Same as #21 on Featured (Justin got a sign-in link 12/13). Featured publishes expert answers on partner sites with a link. | No data for us. | Test, run with #21: 5 answers, measure published links by 1/10. Stop if 0. | Free tier (not checked). Justin: 5 min per answer | proposed |
| 23 | **Fix the Wenatchee World bounce, then add local weekly papers to storm pitches** | loren.benoit@wenatcheeworld.com bounced 12/13. Find the right Wenatchee contact from their staff page, and add small mountain-town weeklies (Leavenworth Echo, Methow Valley News, Hood River News) to the PNW storm list, since Stevens Pass leads the continent this week. | Stevens Pass 43.5" and Mt. Baker 44.8" forecast in 7 days (/where-is-it-snowing, 12/13). Our only yes from a backcountry/local blog came within a day (Coyote Gulch, 1 of 1). | 6 pitches x 7% = about 0.4 links. Small, but links now matter more than ever (#0). | Claude finds and drafts. Justin: 5 min | proposed |
| 24 | **ChatGPT-first pages get the signup box first** | With Google down, ChatGPT is the steady source. Re-rank focus #1 by ChatGPT visits: /where-is-it-snowing 35, /things-to-do-in-park-city-in-winter 29, /wrightwood-snow-forecast 28 (new in the top 3), /things-to-do-in-breckenridge-in-winter 22, /resorts/beech-mountain 20. Put the calendar box after the short answer on any of these that lack it. | loop.json `ai.top_pages_28d` 12/14. ChatGPT 1,141 visits in 28 days. Site signup rate 3.02 per 100 clicks (loop.json `conversion.site`). | Top 5 pages: 134 visits in 28 days x 1 to 3% = 1 to 4 signups a month. Small but it is the traffic we still have. | Claude via focus.md. Justin: 0 min | proposed |
| 25 | **A SnowWay app inside ChatGPT (test)** | Build a small ChatGPT app (OpenAI Apps SDK) that answers "where is it snowing" and "snow forecast for <resort>" from our own data, with a link back and the powder calendar signup. ChatGPT already sends us more visits than anything but Google. | ChatGPT referrals: 1,141 in 28 days (loop.json). Directory reach and install rates for ChatGPT apps: no data. Approval rules and timing: not checked yet, read OpenAI's Apps SDK docs before any build. | No data. Test: cap 2 Claude sessions to build and submit; measure visits with utm_source=chatgpt-app for 30 days after approval. Stop if under 50 visits in 30 days. | Claude: 2 sessions. Justin: 15 min to submit under his OpenAI account | proposed |

Checked 12/14 and left out: **more SoCal snow-town pages.** /wrightwood-snow-forecast is now ChatGPT's #3 landing page, but Big Bear, Idyllwild, Lake Arrowhead and Flagstaff pages already exist (all return 200); only Mt. Baldy and Running Springs are missing, and with Google down a new page has no way in. Revisit after #0. **Perplexity push:** it cites us most (17 of 54 answers) but sent 8 visits in 28 days, so more citations there won't move the goal.

## Push scorecard (Thursday review 12/17)

126 of 1,000 (about 105 without the unverified 21-crew burst). +29 in 9 days since 12/8, about 3 a day. Checkpoint 2
(400 by 12/21) needs 69 a day; 1,000 by 12/31 needs 62 a day. Neither will happen on any lane we run today.
Sources: loop.json 05:30 MT 12/17, PostHog 342148 (Denver days), jm Gmail, Product Hunt.

| Push | Started | Result (the number that decides it) | Call |
|---|---|---|---|
| **Google search** | ongoing | Search Console 68 clicks last 7 days vs 360 the 7 before (through 12/16), position 17.0 vs 14.7. PostHog Google visitors 0 to 2 a day since 12/13 (46 on 12/8) | **Incident, wait.** Prune went live 12/15; judge from 12/22. No new template pages |
| ChatGPT | ongoing | 1,290 referrals in 28 days (1,141 on 12/14). PostHog: 373 people from chatgpt.com in 10 days, the only source that grew | **Keep, lean in.** #24 boxes, #25 app |
| Product Hunt (#3) | 12/16 | 3 points, #111 for the day, 1 comment (ours). 9 visitors, 0 signups, 0 installs (PostHog utm) | **Drop.** No more PH effort. The listing stays as a link |
| LinkedIn launch post | 12/16 | 0 visits from linkedin in PostHog (not sure it was posted) | Hold. No new LinkedIn ask until a post shows a visit |
| Press, daily (22 sent 12/13 to 12/16) | 12/13 | 1 reply (Bellingham Herald, 12/16: "thanks, I appreciate it"), 0 links yet. The one reply was a storm pitch to a reporter who had just written about Baker | **Keep, change:** storm-tied pitches to reporters who just covered that mountain first. Checking for coverage 12/21 |
| Link outreach, 42 emails | 12/3 | Coyote Gulch still sends people: 8 visitors in 14 days. TAOX list: 0 visits. Globe: credit, no link | **Keep** |
| White Christmas TV (#13, 14 sent) | 12/11 | 0 replies in 6 days | One follow-up 12/18 as planned, stop 12/21 |
| Storm totals pitches (13 sent) | 12/12 | 0 replies in 5 days | **Stop** this format; fold into storm-tied press |
| Widget pitches (19 sent, 9 follow-ups sent, 4 drafted 12/17) | 12/8 | 0 replies after 7 to 9 days. 3 of the pass pages are now noindex | Last follow-ups out 12/17. **Close the lane 12/23** if still 0 |
| Instagram cards | 12/8 | 0 visits on any tip or storm campaign in 10 days. 1 visit from "ig" | Weekend cards only (2 a week). Drop fully 12/24 if still 0 |
| Email signups | ongoing | 3 in 7 days (PostHog), 41 on the list (39 on 12/14). Powder calendar box 2 of the 4 in loop.json | Keep the calendar box work (#24). Welcome note still waiting on Resend Pro |
| Crews | 12/8 | 24 new crews in 7 days incl. the burst; 2 real crews and 1 join on 12/16. 0 joins from invite links | **Change:** #1 invite step is still the fix, not built yet |
| iPhone | 12/8 | 33 first downloads (+1, App Store data through 12/14). Android not counted (Play bucket not set) | Keep. Count Android once the bucket is set |
| Bing (#19) | 12/10 | 903 pages indexed, 4,046 impressions and 52 clicks in 28 days. Today's submit: ok but sent 0, "Bing daily quota already used" | Keep. Check the submit job again (focus #7) |
| Affiliate, inline box | 12/16 | 18 clicks in 7 days (Amazon 7, lodging 11), new placement | Keep. One test at a time |
| Title tests (#20) | 12/7 | Measure 1/7 | Hold |

## Proposed 2026-12-17 (Thursday review)

Scouted 13. Six are proposals; seven were checked and left out. All are free. None has our own data yet, so each is a
capped test. Shared reason: Google is down and links plus communities are what we have left. Crews fit groups that
already plan trips together.

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 26 | **Ski club councils (sharper #16)** | Pitch the National Ski Council Federation and 3 regional councils (Far West, Texas, Mid-Atlantic) once each: a free crew for every club trip (who's in, passes, the snow on trip dates), offered as a member benefit they can forward to club trip leaders. One council email reaches many clubs. | NSCF: 30 of the largest US ski councils, about 300,000 members, runs a member benefits program (https://skifederation.org/about-us/). Far West: 10 councils, "probably over 250" clubs (undated, https://skifederation.org/?p=374). Club response rate: no data. Our crews: 0.27 joins per crew from links (12/8). | Test: 4 pitches by 12/21. Decide 1/10 on club crews made. Stop if 0 replies by 1/5. One forwarded email to club leaders could mean several crews; no data on size. | Claude drafts. Justin: 10 min | proposed |
| 27 | **The Ski Moms: partner listing or podcast guest** | Pitch The Ski Moms (podcast, Facebook group, partner program) on SnowWay crews for family trips: a free-tool listing in their partner list, or a guest spot on the podcast. | Group "over 15,000" members per their own podcast page (https://www.buzzsprout.com/1882919/episodes/16150220-growing-the-ski-moms-resources-and-community); podcast 1k to 10k monthly listeners (https://podcast.feedspot.com/skiing_podcasts/). They already run partner discounts (Ski Butlers). Our family pages: /guides/colorado-ski-resorts-for-families is cited by ChatGPT (12/13). | Test: 1 pitch. Measure utm visits and crews for 30 days after any mention. Stop if no reply in 14 days. | Claude drafts. Justin: 5 min | proposed |
| 28 | **Women Who Ski: crew link for their group trips** | Pitch Women Who Ski on a free crew for each of their organized trips, through their "Partner With Us" page. | Facebook group passed 18,000 members (May 2026), runs group trips (Big Sky, Park City in 2026) (https://chrysalis-piccolo-xplj.squarespace.com/faqs). May expect paid partnerships (not checked). | Test: 1 pitch. Skip if they quote a fee (paid is a separate decision). | Claude drafts. Justin: 5 min | proposed |
| 29 | **Ski podcast guest pitches** | Pitch 3 shows as "solo founder built a site that ranks 330 resorts by the snow coming": SnowBrains Podcast (has hosted app founders), Wintry Mix, Low Pressure. | Feedspot audience estimates: Wintry Mix and Low Pressure 10k to 50k monthly listeners each (https://podcast.feedspot.com/skiing_podcasts/). SnowBrains hosted the AspectAvy app founder (https://snowbrains.com/category/snowbrains-podcast/). | Test: 3 pitches. Episodes air weeks later, so this pays off in January. Measure utm visits per show. Stop if 0 replies in 21 days. | Claude drafts. Justin: 5 min to send, about 1 hour per recording | proposed |
| 30 | **SkiTalk forum: ask the admins, then one useful thread** | Justin registers as a vendor (staff set industry badges) and asks the admins if a post is OK, then posts one useful thread (for example the measured-vs-forecast snow finding). Manual only. | About 12,787 members (undated). Has a thread on "Ski sites according to ChatGPT" (https://www.skitalk.com/threads/ski-sites-according-to-chatgpt.37028/post-1084678); vendor badge thread (https://www.skitalk.com/threads/attn-ski-industry-professionals.95/post-553). No written promo rule found. | Test: 1 thread. Measure visits from skitalk.com for 14 days. Stop at 1 post if under 10 visits. | Claude drafts the admin note and the thread. Justin: 20 min | proposed |
| 31 | **App Store featuring nomination for a January storm event (moves #11 up)** | In App Store Connect > Featuring > Nominations, nominate powder alerts plus crews for MLK weekend. Apple wants at least 2 weeks' notice, so it has to go in by about 1/1. The Presidents' Day nomination stays as planned. | "All apps" qualify for App of the Day; at least 2 weeks' notice (https://developer.apple.com/app-store/getting-featured). Our base: about 1 to 5 first downloads a day (loop.json). 0 US ratings (12/11), which may hurt the odds. | No data. Test: 1 nomination. Measure first downloads the week of MLK vs the week before. | Claude drafts the text. Justin: 15 min in App Store Connect | proposed |

Checked 12/17 and left out: **gift guides** (REI, Treeline, Freeskier and Outside 2026 guides list gear, not apps).
**Perplexity Publishers Program and Microsoft's Copilot publisher marketplace** (invite-only or big publishers; no form
for small sites). **Ski newsletters taking tool submissions** (none found). **Wikipedia** (we'd fail notability).
**TikTok and Shorts storm clips** (only general benchmarks, TikTok 3.4% engagement per Dash Social; recurring time cost,
and Instagram brought 0 visits in 10 days). **Ski Facebook groups and Discords, open posting** (sizes from a third-party
directory, rules unknown; Reddit-style ban risk). **r/skiing wiki tools list** (could not fetch, not verified).

## Push scorecard (Monday review 12/21)

Checkpoint 2: 114 of 400, missed by 286. 12/14 was about 100 clean (121 minus the 21 bot crews), so +14 in 7 days,
2 a day. 1,000 by 12/31 needs 89 a day. Sources: loop.json 05:30 MT 12/21 (App Store data through 12/17),
PostHog 342148 (Denver days), jm Gmail.

| Push | Started | Result (the number that decides it) | Call |
|---|---|---|---|
| **Google search** | ongoing | Search Console 0 clicks and 281 impressions in the 7 days to 12/20, vs 220 and 55,080 the 7 before. PostHog Google visitors 3 in 7 days | **Incident, wait.** Prune judged from 12/22. Search Console > Pages is the first check |
| **Bing and its partners** | 12/10 | 84 people in 7 days (Bing 57, Yahoo 14, DuckDuckGo 11, Ecosia 2) vs 3 from Google. Bing 1,001 pages indexed, 83 clicks in 28 days. But the daily submit sent 0 again (5th time) | **Keep, fix the submit.** Proposal 32 |
| **ChatGPT** | ongoing | Visitors tagged utm_source=chatgpt.com by day: 56 (12/14), 18 (12/17), 31 (12/20). 467 in 14 days. Recovering | **Keep, lean in.** #24 boxes |
| AI citations | 12/6 | 12/20: 33 of 317 answers cite us (10%, was 8% on 12/13). Perplexity 28 of 54 (was 17), ChatGPT 2 (was 7), Claude 3, Google's three engines 0 | Keep. ChatGPT citations fell while ChatGPT visits held |
| Quality backlinks | 12/3 | 8 (6 on 12/13). New: mountaincars.com, sheepnav.com. 83 domains in all | Keep |
| Press, daily (about 45 sent 12/13 to 12/20) | 12/13 | 1 reply (polite thanks), 0 stories or links found. Tracked visits in 14 days: KBOI 2, KATU 1, Sandy Post 1, KNDU 1 | **Keep to 12/31** (Justin's daily ask), storm-tied only. If 0 coverage by 12/31, propose cutting to 3 a week |
| White Christmas TV (#13, 14 + 14 follow-ups) | 12/11 | 0 replies. 2 visits (KBOI) | **Stop** (stop rule 12/21 met). No more touches |
| Widget pitches (19 + follow-ups) | 12/8 | 0 replies in 13 days | Close 12/23 as planned |
| App lists and rental widgets (9 + 9 follow-ups) | 12/12 | 0 replies, 1 auto-reply (Mitch Tobin, out to 1/4) | **Close.** Last touch sent 12/19 |
| Instagram cards | 12/8 | 1 visit from "ig" in 14 days, 0 on any tip campaign | Drop fully 12/24 if still 0 (rule from 12/17) |
| Product Hunt | 12/16 | 14 visitors in 14 days, 0 signups | Dropped 12/17. The listing stays |
| Email signups | ongoing | 43 (+4 in 7 days). 2 of the 4 came from Canadian resort pages (Blue Mountain, Mont-Sainte-Anne) | Keep. Proposal 33 |
| Crews | 12/8 | 4 new crews in 7 days, 2 joins on 12/20, 0 from invite links | #1 invite step still the fix |
| iPhone | 12/8 | 38 first downloads (+6 in 7 days). 1 US rating (Apple lookup 12/21; 0 on 12/11) | Keep. Proposal 34 |
| Affiliate, inline box | 12/16 | 12 clicks in 7 days (9 the week before) | Keep |
| Qwoted (#21) | 12/14 | Not approved. 12/19 and 12/20 digests: nothing that fits | Hold |

## Proposed 2026-12-21 (Monday review)

Scouted 7. Five are proposals; two were checked and left out.

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 32 | **IndexNow for every changed page, not just forecasts** | The daily Bing URL submit hits "daily quota already used" (sent 0 on 5 of the last 8 days). IndexNow has no such cap: one POST takes up to 10,000 URLs, and Bing, Yandex and others share it. Send every page we change each day (and the prune's noindex pages once, so Bing drops them too). Page routine work through focus.md, no page change. | IndexNow docs: "You can submit up to 10,000 URLs per post" (https://www.indexnow.org/documentation, fetched 12/21). Bing and its partners sent 84 people in 7 days vs 3 from Google (PostHog). loop.json `indexnow_forecasts_sent_on` is null today. | No data on lift. Test: 14 days. Measure Bing pages in index (1,001) and Bing clicks (83 in 28 days). Keep if either grows faster than the last 14 days (826 to 1,001 pages). | Claude, 1 routine session. Justin: 0 min | proposed |
| 33 | **Canada press and clubs on storm days** | Add BC, Alberta, Ontario and Quebec outlets to press-targets.md, pitched on storm days like the US list. Today Mount Washington (BC) leads North America with 42.2" in 7 days. | 2 of the 4 signups last week came from Canadian resort pages (loop.json `signups_last_week`). /resorts/blue-mountain-ontario is #7 of ChatGPT's landing pages (21 visits in 28 days). Canadian pitch results: no data. | Test: 5 pitches by 12/31, same rules as US press. Measure replies and utm visits. Stop if 0 replies by 1/10. | Claude drafts. Justin: 5 min | proposed (1 drafted today as the first test, Justin sends or skips) |
| 34 | **Ask for an App Store rating at a second happy moment** | The iPhone app asks for a rating only after a tracked ski day (TrackView). Add the same Apple prompt after a powder alert is opened or a crew join, where Apple's limit allows. Same on Android (AppReview.kt). App change, so Justin approves and it ships with the next build. | 1 US rating (Apple lookup, 12/21). Apple: "You can prompt for ratings up to three times in a 365-day period" (https://developer.apple.com/app-store/ratings-and-reviews/). 29 app push devices (loop.json). | No data on prompt rate. Test: 1 build. Measure US rating count 14 days after release. Ratings also unlock star ratings on /app (already coded). | Claude, part of the next build. Justin: 0 min beyond the release | proposed |
| 35 | **New Year crew ask in the Thursday 12/24 email** | One short block in the Thursday report: "Skiing with friends over New Year or MLK? Start a crew" with the crew link. The list already gets the Thursday email, so nothing new to set up. | 43 subscribers (loop.json). 2 crew joins 12/20 (PostHog), so holiday groups are forming. Our email open and click rates: no data shown yet. | Test: 1 email. Measure crew_created with utm_source=newsletter by 12/31. At most a few crews, each 2 to 6 people. | Claude drafts the block. Justin: 2 min to OK | proposed |
| 36 | **Close the dead lanes, move the time to storm press and Bing** | White Christmas TV, app lists and rental widgets get no more touches. The widget lane closes 12/23. That frees about 9 drafts a day of review time. | 0 replies from 28 White Christmas emails, 18 app list and rental emails, 19+ widget emails (tracker). | Saves Justin about 10 minutes a day. | 0 | proposed (needs only an OK) |

Checked 12/21 and left out: **YouTube creators who link us** (6 visits from youtube.com in 30 days, but the referrer
shows no video, so we can't find who). **Facebook shares** (about 15 visits in 30 days spread over 12 pages; organic,
nothing to pitch).

## Open opportunities, ranked 12/21 (people per hour of Justin's time)
1. #36 close dead lanes (0 min, saves time). 2. #32 IndexNow (0 min, Bing is our only growing search source).
3. #35 New Year crew ask (2 min). 4. #24 calendar box on ChatGPT pages (0 min, approval pages only). 5. #1 crew invite
step (0 min, build). 6. #34 rating prompt (next build). 7. #33 Canada press (5 min). 8. #31 App Store MLK nomination
(due by about 1/1). 9. #26 ski club councils. 10. #29 ski podcasts. 11. #27 Ski Moms. 12. #28 Women Who Ski.
13. #30 SkiTalk. 14. #21 Qwoted (no fitting requests in 3 digests). 15. #22 Featured. 16. #25 ChatGPT app.
Dropped or closed: #3 Product Hunt, #13 White Christmas TV, widget lane (12/23), app lists and rental widgets.

## Notes 2026-12-23 (daily)
- **#35, New Year crew ask: copy ready for Thursday 12/24, waits on Justin's yes.** Block for the Thursday report:
  "**Skiing with friends over New Year or MLK?** Start a crew and send one link. Everyone adds their pass, and you see the
  resorts you can all ski, ranked by the snow coming. [Start a crew](https://snowway.app/crew?utm_source=newsletter&utm_medium=email&utm_campaign=new-year-crew)"
- **#33, Canada press:** the top 5 in North America today include 4 BC resorts (Mount Washington 43.0", Mount Seymour 36.4",
  Grouse 35.6", Cypress 33.3"). Vancouver outlets are the obvious pitch. Held until Justin approves.
- **Press lane, first win:** GV Wire published 12/22 with our China Peak numbers. That is 1 story from about 48 press emails.
  It sent 5 visitor-days and 0 signups so far (PostHog), so count it as a local link first and traffic second.
- **Widget lane closed 12/23** as planned (part of #36).

## Push scorecard (Thursday review 12/24)

127 of 1,000. +18 in the last 7 days (loop.json: email 3, crew members 13, iPhone 2), about 3 a day, and 8 of those are
one-person crews we can't confirm. 1,000 by 12/31 needs 125 a day and will not happen. Sources: loop.json 05:30 MT 12/24
(App Store data through 12/19), PostHog 342148 (last 7 days vs the 7 before), jm Gmail.

| Push | Started | Result (the number that decides it) | Call |
|---|---|---|---|
| **12/15 prune (all-engine noindex)** | 12/15 | ChatGPT visitors to the pruned page types: 16 to 25 a day (12/11 to 12/15), then 0 to 3 a day since. Google is still at 0, so there is no gain yet to set against it | **Change.** Proposal 37: hide them from Google only |
| **Google recovery (293 pages)** | 12/22 | 0 clicks and 106 impressions in 7 days. Too early | Judge from 12/29 |
| **Bing and its partners** | 12/10 | About 105 people in 7 days (Bing 68, DuckDuckGo 21, Yahoo 15, Ecosia 1) vs 55 the 7 before | **Keep.** Growing fastest |
| **ChatGPT** | ongoing | 194 people in 7 days vs 278 the 7 before. The drop matches the prune; indexed pages held | **Keep**, fix with 37 |
| ChatGPT ad ($25 a day) | 12/16 | No visit in PostHog carries an ad tag, so we can't see one result from it | **Check today.** Proposal 38 |
| **Press, storm-tied** (about 52 sent) | 12/13 | 1 story (GV Wire), 6 visitors, 0 signups, and the reporter now wants an update before each big storm. The Fresno Chamber looks to have reposted it (search result; the page gave our tools a 404) | **Keep.** Proposal 39 |
| Instagram cards | 12/8 | 1 visitor in 7 days, 0 on any tip or storm campaign | **Dropped** (rule set 12/17). No more card asks |
| Widget lane, White Christmas TV, app lists | 12/8 to 12/12 | 0 yes | Closed |
| Email signups | ongoing | 3 in 7 days (Snowshoe, Mont-Sainte-Anne, Deer Valley), all resort pages. List 44 | Keep. #24 boxes, new order in focus.md #1 |
| Crews | 12/8 | 14 new crews and 13 members in 7 days, 0 joins from links. The new sharing apps are in store review | Hold. Judge 14 days after they go live |
| iPhone | 12/8 | 39 first downloads, +2 in 7 days (data through 12/19) | Keep. #31 nomination is due about 1/1 |
| Affiliate, inline box | 12/16 | 6 clicks in 7 days vs 18 the 7 before. Dated stay pages: 15 clicks (12 on one page, Mt. Baldy, so maybe one person) | Keep the test to 12/30, then decide |
| New Year crew ask (#35) | not run | No yes before today's 7:30 AM report | Move to 12/31 for MLK (proposal 40) |

## Proposed 2026-12-24 (Thursday review)

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 37 | **Give the pruned pages back to ChatGPT and Bing, still hidden from Google** | The 12/15 prune used a tag every engine obeys. Swap it for the Google-only tag the site already uses since 12/22, and put the pages back in the Bing sitemap and IndexNow. No visible page change. | OpenAI: noindex keeps a page out of ChatGPT search ([publisher FAQ](https://help.openai.com/en/articles/12627856-publishers-and-developers-faq)). Pruned types: about 20 ChatGPT visitors a day on 12/11 to 12/14, 2 a day on 12/16 to 12/23. Compared pages that stayed indexed: 52 to 53. | If they all come back: 18 more a day, about 125 a week. At 0.5 to 1 signup per 100 visitors (3 signups in 7 days, about 1 per 100 on 12/8) that is about 1 signup a week. It is mostly traffic. How fast ChatGPT picks them up again: no data. | Claude, 1 routine session. Justin: 1 min. Risk: Google gets the same signal as today, so low | proposed, **do first** |
| 38 | **Check the ChatGPT ad, then tag it or pause it** | Open the ad, read clicks and spend, and add utm_source=chatgpt-ad to its link. If it has no clicks, pause it now instead of 1/2. | Live since 12/16 at $25 a day on the $500 credit (JUSTIN_TODO), so up to about $200 used. PostHog shows no campaign tag for it in 10 days. It may be sending people untagged or to the app stores; we can't tell. | No data. Stop rule: pause if under 20 tagged visits in the next 4 days. | Justin: 5 min. Saves up to $25 a day of credit, and of the card once the credit runs out | proposed |
| 39 | **Storm heads-up list for reporters** | Anyone who replies or publishes gets a short note with their mountain's numbers a few days before a big storm. Claude drafts it on storm days, Justin sends. | Anthony Haddad (GV Wire) asked for exactly this 12/23. About 52 press emails brought 1 story and 1 other friendly reply (Bellingham Herald). | One person today. Repeat stories from a warm reporter: no data. Measure stories per update through 1/31. | Justin: 1 min per storm | started with GV Wire (he said yes); proposed as the standard step |
| 40 | **#35 moved to the 12/31 report, aimed at MLK** | Same block, new first line: "Skiing with friends over MLK weekend (Jan 16 to 18)? Start a crew and send one link." | Missed today's report. 44 subscribers. "mlk weekend ski" had 1,300 Google searches in Jan 2026 (DataForSEO, 12/10). | At most a few crews. Measure crew_created with utm_source=newsletter by 1/7. | Justin: 1 min to OK | proposed (replaces #35) |
| 41 | **Get listed as an Open-Meteo app** | Open-Meteo's GitHub README has a "Who is using Open-Meteo?" list and takes additions by pull request. | [The README](https://github.com/open-meteo/open-meteo/blob/main/README.md) (read through search results 12/24, not opened). We have 8 quality linking domains. | 1 link and a few developer visits. No data on visits. | Do it **after** the paid Open-Meteo plan (already on Justin's list): their free API is for non-commercial use. Justin: 2 min | proposed, waits on the paid plan |

Looked at and left out: **road condition and "closest ski resort to" pages as a new push** (about 21 and 15 visitor-days in
two weeks, too small for a proposal; the road pages went into focus.md #1). **More Berkshires and Connecticut pages** (no new
pages until Google recovers).

## Open opportunities, ranked 12/24 (people per hour of Justin's time)
1. #37 pruned pages back to ChatGPT and Bing (1 min). 2. #38 ChatGPT ad check (5 min, today). 3. #32 IndexNow for all changed
pages (0 min, pairs with 37). 4. #40 MLK crew ask (1 min, by 12/30). 5. #31 App Store MLK nomination (15 min, by about 1/1).
6. #39 storm heads-up list. 7. #33 Canada press. 8. #1 crew invite step (partly shipped 12/22, in store review). 9. #34 rating
prompt. 10. #26 ski club councils. 11. #29 podcasts. 12. #27 Ski Moms. 13. #28 Women Who Ski. 14. #30 SkiTalk. 15. #41
Open-Meteo. 16. #21 Qwoted. 17. #22 Featured. 18. #25 ChatGPT app.
Dropped: Instagram cards (12/24). #35 replaced by #40.

## Push scorecard (Monday review 12/28)

Checkpoint 3: 137 of 700, missed by 563. +23 since 12/21 (email +3, crew members +16, iPhone +4), about 3 a day. Many of the crew
members are alone in new crews, so the firm part is smaller. 1,000 by 12/31 needs 288 a day and will not happen. Sources: loop.json
05:30 MT 12/28 (App Store data through 12/23), PostHog 342148 (last 7 days vs the 7 before), jm Gmail.

| Push | Started | Result (the number that decides it) | Call |
|---|---|---|---|
| **ChatGPT** | ongoing | 274 people in 7 days vs 217. 55 on 12/27 | **Keep.** Biggest source. Add #37 |
| **Bing and its partners** | 12/10 | Bing 58 (57), DuckDuckGo 44 (11), Yahoo 26 (14), Ecosia 4 (2). 1,128 pages indexed. Submit sent 76 today | **Keep** |
| **All visitors** | ongoing | 184 on 12/27, the best of the 16 days checked | Traffic grows, signups don't. Work on signups |
| **12/15 prune (all-engine noindex)** | 12/15 | Pruned types: 0 to 2 ChatGPT visitors a day (12/19 to 12/27). Big Bear, hidden from Google only: 25 in 7 days | **Change**, #37, waiting on Justin since 12/24 |
| **Google recovery (293 pages)** | 12/22 | 0 clicks, 96 impressions in 7 days | Judge from 12/29 |
| **Press, storm-tied** | 12/13 | Sent: 1 story (GV Wire), 6 visitors in 7 days, 0 signups. **Not sent: every draft since 12/24** | **Change.** 5 a day at most, #42. The 12/31 call: keep, because the one story brought a repeat reporter, but only at that size |
| ChatGPT ad ($25 a day) | 12/16 | 0 visits with an ad or paid tag in 16 days | **Pause unless Justin sees clicks**, #38 |
| Email signups | ongoing | 3 in the last 7 days (Deer Valley, a gear guide, Sugarloaf). List 46 | Keep. Test in focus.md #1 |
| App email offer | since 12/7 | Shown 318 times to 54 people in 21 days. 1 signup in the iPhone app in the same time | **Change**, #43 |
| Crews | 12/8 | 17 new crews and 16 members in 7 days, 0 joins from links | Hold. Judge 14 days after the 12/22 builds go live |
| iPhone | 12/8 | 42 first downloads, +1 in loop.json's last 7 days (data through 12/23) | Keep. #31 is due by about 1/1 |
| AI citations | 12/6 | 12/27: 2 of 259 usable answers cite us, 5 of 263 on 12/20 for the same engines. Perplexity was not measured: its API is out of credit (it was 28 of 54 on 12/20) | Keep. Don't read the drop in the total as real |
| Quality backlinks | 12/3 | loop.json says 11 (8 on 12/20). One of the 3 new ones, firstsited.com, sells lists of new websites, so count 10. morningupdate.org would not open for us. All domains fell 83 to 17; cause not checked | Keep |
| Affiliate, inline box | 12/16 | 14 clicks in 7 days vs 12. Stay pages 14, but 12 are on one page (Mt. Baldy), so maybe one person | Keep to 12/30, then decide |

## Proposed 2026-12-28 (Monday review)

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 42 | **Press: 5 drafts a day at most, one-day life** | Best first. Anything not sent that day is dead and is not redrafted, unless the storm still matters and it is still a top 5 pitch. | 0 press sends since 12/23, while 40 pitches sat in Drafts. When drafts did go out, about 52 emails brought 1 story. | 5 a day x 1 in 52 = about 1 story every 10 sending days, if they are sent. | Justin: 5 min a day, down from 14 | started 12/28, Justin can change it |
| 43 | **Fix the email offer in the iPhone app** | It is shown about 6 times per person and almost nobody signs up. Show it once, right after someone adds a mountain or turns on an alert, with one line about what they get. Ships with the next build. First check that in-app signups are tracked under this event. | PostHog, 21 days: shown 318 times to 54 people, closed by 11, 1 signup from the iPhone app. | 54 people in 21 days is about 18 a week. At 5 to 10% that is about 1 to 2 emails a week, vs 0.3 now. The 5 to 10% is a guess, so it is a **test**: judge 14 days after release, keep if above 1 in 54. | Claude, part of the next build. Justin: 0 min beyond the release | proposed |
| 44 | **Storm scorecard: forecast vs what fell** | On Mon 1/4, compare our 12/28 forecast with the snow the stations measured at Tahoe and Mammoth, good or bad. Send it to GV Wire and any reporter who wrote back, and put it in the 1/7 Thursday report. No new page. | Forecasts disagree a lot right now: OnTheSnow had Palisades at 45 to 83" on 12/27 (https://www.onthesnow.com/news/snow-before-you-go/), Mountainwatch 290 cm, about 114" (https://www.mountainwatch.com/Snow-news/world-snow-wrap-december-28-2026-christmas-storms-deliver-powder-across-the-northern-hemisphere/), we have 88". Coyote Gulch ran our measured-snow study within a day. | No data on this format. Test: 5 emails, stop if 0 replies by 1/15. Risk: our forecast may look bad. Saying so is the point. | Claude. Justin: 5 min on 1/4 | proposed |
| 45 | **New England Weather Guy (Substack)** | One pitch: our /new-england table, free to use with a link. | "Over 5,000 subscribers" on the sign-up page (https://neweatherguy.substack.com). AI engines cite it for "New England ski forecast this weekend", where they don't cite us (loop.json, 12/27). The Boston Globe already uses that table. No contact email was found and we could not see posts. | 1 pitch at our 7% yes rate. Visits: no data. Stop if no reply in 14 days. | Claude finds the contact. Justin: 1 min | proposed |
| 46 | **Unofficial Networks and SnowBrains: a storm table** | One email each on a storm day with the top 10 resorts and the measured 48-hour totals. | Unofficial Networks is cited on 4 of the questions where AI leaves us out, SnowBrains on 1 (loop.json, 12/27). SnowBrains invites submissions (https://snowbrains.com/contact/). Both had one pitch in November, no reply logged. | 2 pitches at 7%. Small odds, but links from sites AI already reads. Stop after 1 each. | Claude. Justin: 2 min | proposed |
| 47 | **Ski bus riders: a crew link and forecast for each bus day** | Pitch one operator, Sports Basement (Saturday Tahoe bus and a Big Bear bus): a free forecast and crew link in the rider email. | Its Sierra-at-Tahoe bus leaves every Saturday from $109 a seat (https://www.sportsbasement.com/products/sierra-at-tahoe-ski-bus, seen in search results 12/28, the page would not open for us). Riders per bus and reply rate: no data. | No data. Test: 1 pitch in January, measure crews and utm visits for 30 days. | Claude. Justin: 1 min | proposed |

Checked 12/28: **#25 ChatGPT app.** OpenAI now takes apps as part of a plugin, and the review needs a live server address
(https://developers.openai.com/apps-sdk/deploy/submission, read through search results). That is more work than the two sessions we
guessed, so it stays low. **Bing's AI Performance report** shows Copilot citations by page for free
(https://blogs.bing.com/webmaster/February-2026/Introducing-AI-Performance-in-Bing-Webmaster-Tools-Public-Preview); add it to the
monthly Copilot check. **Bluesky and Threads snow accounts:** one search found nothing useful, so no proposal.

**12/29 note on #42:** the "0 press sends" evidence is out of date. Justin's inbox sent all 30 waiting drafts on 12/28. The 5 a day cap stays, and
now there is only ever one draft per person (press-targets.md). Judge this batch on 1/4: 26 emails delivered to 13 outlets, 4 bounced.

## Open opportunities, ranked 12/28 (people per hour of Justin's time)
1. #37 pruned pages back to ChatGPT and Bing (1 min). 2. #38 ChatGPT ad check or pause (5 min). 3. #43 app email offer (0 min, next
build). 4. #40 MLK crew ask (1 min, by 12/30). 5. #31 App Store MLK nomination (15 min, by about 1/1). 6. #32 IndexNow for all changed
pages (0 min). 7. #44 storm scorecard (5 min, 1/4). 8. #39 storm heads-up list. 9. #46 Unofficial Networks and SnowBrains. 10. #45 New
England Weather Guy. 11. #1 crew invite step (in store review 12/22). 12. #34 rating prompt. 13. #33 Canada press. 14. #26 ski club
councils. 15. #29 podcasts. 16. #47 ski buses. 17. #27 Ski Moms. 18. #28 Women Who Ski. 19. #30 SkiTalk. 20. #41 Open-Meteo.
21. #21 Qwoted. 22. #22 Featured. 23. #25 ChatGPT app.

**12/30 decisions:** the inline affiliate box stays for good (17 clicks in 7 days vs 10, 40 in 28 days, loop.json), test closed. Next affiliate test gets picked
at Thursday's review. The winter town signup box stays, no more checks (45 visitors, 0 signups since 12/9). #44 (storm scorecard) needs the Palisades station checked first.

## Push scorecard (Thursday review 12/31, the goal deadline)

**137 of 1,000. Missed.** From 97 on 12/8: email 39 to 49, crew members 18 to 49 (many are alone in a new crew), iPhone first downloads 40 to 39 after two restatements. Sources: loop.json 05:30 MT
12/31 (App Store data through 12/23), PostHog 342148, jm Gmail. Weekly visitor numbers are daily visitors added up, 12/24 to 12/30 vs 12/17 to 12/23.

| Push | Started | Result (the number that decides it) | Call |
|---|---|---|---|
| **ChatGPT** | ongoing | 314 vs 193 (+63%) | **Keep.** Biggest source. #37 still waiting |
| **Bing and its partners** | 12/10 | 165 vs 107. 1,166 pages indexed. URL submit is out of monthly quota | **Keep.** #32 matters more now |
| **All visitors** | ongoing | 1,102 vs 807 (+37%) | Traffic grows |
| **Email signups** | ongoing | 5 in 7 days, about 1 per 220 visitors. 4 of 5 from resort or pass pages | **Change:** the weak spot. #52 |
| Storm alert box on pass pages | 12/28 | 1 signup (Donner Pass, day 2) | Keep, judge 1/11 |
| Google recovery (293 pages) | 12/22 | Search Console: 1 click in 7 days. PostHog: 21 visitors vs 4. They disagree | Hold, next read 1/5 |
| Press, storm-tied | 12/13 | 1 story (GV Wire), none since. The 12/28 batch: 0 replies in 3 days. 7 more went out 12/30, 0 replies or bounces after one day. gvwire.com sent 0 visitors in 7 days (6 before) | **Keep to the 1/4 check.** If the 12/28 batch still has 0 replies, propose 2 or 3 a week, storm days only |
| Email to the list | ongoing | In 14 days 26 of 46 people opened at least one email. 1 click recorded in 21 days | **Change:** people read, nobody acts. #48 |
| Crews | 12/8 | loop.json: 5 new crews in 7 days, 0 joins from links | Hold. Judge 14 days after the 12/22 builds go live |
| iPhone | 12/8 | 0 new first downloads in the data we have (stuck at 12/23) | Keep. #49 |
| ChatGPT ad ($25 a day) | 12/16 | Still no visit with an ad tag | **Pause unless Justin sees clicks**, #38 |
| Affiliate, inline box | 12/16 | 16 clicks in 7 days vs 6 | Kept. Stay pages fell to 0 (15 before) |
| Quality backlinks, AI citations | 12/3, 12/6 | No new check since 12/27 | Next Monday |

## Proposed 2026-12-31 (Thursday review)

| # | Idea | How it works | Evidence | Expected result (math) | Cost | Status |
|---|---|---|---|---|---|---|
| 48 | **One forward ask in the 1/7 Thursday report** | Last line: "Know someone who'd want this? Forward it, they can sign up here", with a tagged link. Goes with #40 (MLK crew ask), which missed today's report. | 26 of 46 people opened at least one email in 14 days, 1 click recorded in 21 days (PostHog). No data on forwards. | Test. Probably 0 to 3 signups from 49 people. Measure signups with utm_campaign=forward by 1/14, then keep or drop. | Claude writes it. Justin: 1 min to OK | proposed |
| 49 | **App Store: nominate Presidents' Day, skip MLK (replaces #31)** | Apple now asks for 3 weeks on one page and 2 on another. MLK weekend is 16 days away, so it's likely too late. Presidents' Day (Mon 2/15) is 6 weeks out. Text is ready below. | "minimum lead time of 3 weeks" (https://developer.apple.com/help/app-store-connect/manage-featuring-nominations/nominate-your-app-for-featuring/) and "minimum of two weeks notice" (https://developer.apple.com/app-store/getting-featured), both read through search results 12/31. | No data. 1 nomination, measure first downloads that week vs the week before. | Justin: 10 min in App Store Connect by 1/15 | proposed |
| 50 | **Ski carpool groups on Meetup** | One message each to 5 organizers: a free crew page for each carpool day, with who's in, passes and the snow for that date. Start with SnowPals (Bay Area to Tahoe), Reno Tahoe Ski Snowboard, a Denver Epic and Ikon carpool group and the Las Vegas carpool group. | They run rides by pass and resort, which is what a crew does. Reno Tahoe says it partners with other clubs (https://www.meetup.com/Reno-Tahoe-Ski-Snowboard-Meetup-Group). Meetup counts about 104,000 members in 134 US ski and snowboard groups (https://www.meetup.com/topics/skiing-and-snow-boarding/us, undated). All read through search results 12/31. | Reply rate: no data. Test: 5 messages by 1/15, measure crews made by 1/31. Stop if 0 replies. | Claude drafts. Justin: 10 min, sent from his Meetup account | proposed |
| 51 | **"Is it open today?" on storm days** | A dated status for resorts closed by weather, from each resort's own page, The page routine built it 12/30 for resort, state and city pages. Two steps left: check resort sites every morning of a big storm (entries last one day), and show it on pass pages like Donner. | At least 7 Sierra resorts closed 12/30 and 3 have confirmed they stay closed 12/31, while our Tahoe page said 10 of 10 open again this morning, because the 12/30 entries had expired. Donner Pass got 53 visitors in 7 days, 47 from ChatGPT. Visits for closure questions: no data. | Mostly trust. Measure ChatGPT visitors to Sierra pages the week after the next storm vs this week. | Claude, 1 session. Justin: 0 min | built 12/30; the morning check and pass pages are proposed |
| 52 | **Send readers of pages that never convert to the Powder Calendar page** | On 4 pages (Epic Day Pass, Ikon resorts, Big Bear, pass price dates), add one line after the short answer: "Free: when it really snows at your resort", linking to /powder-calendar. | /powder-calendar: 8 signups from 22 visitors in 28 days. Those 4 pages: 0 signups from about 165 visitors (PostHog). People who reach the calendar page already want it, so expect a much lower rate. | About 165 visitors x 5% click x 36% = about 3 signups in 28 days, vs 0 now. The 5% is a guess, so it's a test: 28 days, keep if 2 or more. | Claude, 1 routine session. Justin: OK on any `guard: approval` page | proposed |

**Text for #49, ready to paste.** Name: "Presidents' Day powder with friends". Description: "SnowWay ranks 330 North American ski resorts by the snow in the forecast. For Presidents' Day weekend, friends can start
a crew, add everyone's ski passes, and see which resorts they can all ride and where the snow is falling. Powder alerts tell them when a storm is coming. The forecast and crews are free."

## A January goal for Justin to pick (numbers from 12/31)
Suggested measure: **email subscribers**, because it's the one count we can check and write to. One-person crews made the old number look bigger than it was.
Traffic now is about 150 visitors a day, or about 4,650 in January if it holds. We start from 49.
- **Current rate** (about 0.5 signups per 100 visitors): +23, so about **72** by 1/31.
- **Double the rate** (1 per 100, what we measured on 12/8): +46, so about **95** by 1/31.
- **Suggestion: 95 by 1/31.** It needs a better signup rate, not more traffic. Keep iPhone first downloads as the second number.

## Open opportunities, ranked 12/31 (people per hour of Justin's time)
1. #37 pruned pages back to ChatGPT and Bing (1 min). 2. #52 calendar line on 4 pages (0 min). 3. #38 ChatGPT ad check or pause (5 min). 4. #40 MLK crew ask plus #48 forward ask, both in the 1/7 report (2 min).
5. #43 app email offer (next build). 6. #32 IndexNow (0 min, Bing quota is used up). 7. #51 storm status. 8. #49 Presidents' Day nomination (10 min, by 1/15). 9. #44 storm scorecard (1/4, needs the Palisades station and
Mountain High checked first). 10. #50 Meetup carpools. 11. #39 reporter storm list. 12. #46 Unofficial Networks and SnowBrains. 13. #45 New England Weather Guy. 14. #34 rating prompt. 15. #33 Canada press.
16. #26 ski councils. 17. #29 podcasts. 18. #47 ski buses. 19. #27 Ski Moms. 20. #28 Women Who Ski. 21. #30 SkiTalk. 22. #41 Open-Meteo. 23. #21 Qwoted. 24. #22 Featured. 25. #25 ChatGPT app.
Closed: #31 (replaced by #49). **Next affiliate test:** none until the storm pages are right.
