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
| Signup box on winter town pages | 12/9 | Too early | Measure 12/16 |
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
| Signup box on winter town pages | 12/9 | Too early | Measure 12/16 |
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
