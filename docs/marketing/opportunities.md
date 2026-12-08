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
| 6 | **College and university ski clubs** | Free club crew (everyone's pass, trip planning, the club's ski days) plus a year of Plus for the club officers. GoMarketMe's match list surfaced KU Ski/Snowboard Club. Start with 15 clubs that run MLK trips. | No data for clubs. | Test: 15 pitches, measured by club crew sign-ups by 12/31. One club crew is about 20 to 60 members (no data for us; club sizes vary). | Claude drafts. Justin: 15 min. Plus codes need 2.1 | proposed |
| 7 | **Paid installs, small test** | Apple Search Ads on "ski app", "snow forecast app" and "ski tracker" (people already searching the App Store), instead of Meta first. | US Meta app installs, all industries: $10.68 each in Nov 2026 ([Superads, US cost per app install](https://www.superads.ai/facebook-ads-costs/cost-per-app-install/united-states)). Apple Ads costs by category: [AppTweak Apple Ads benchmarks 2026](https://www.apptweak.com/en/aso-blog/apple-ads-benchmarks) (read the Weather and Sports rows before setup). "ski app" gets 1,900 Google searches a month (DataForSEO, 12/4). | $300 at $10.68 = about 28 installs on Meta. Apple Ads may cost less per install; check AppTweak's category rows first. Correction: my 12/8 chat estimate of $1 to $3 per install had no source and was too low. | $300 cap, 10 days, stop at day 5 if over $10 per install. Justin: 30 min setup | proposed |
| 8 | **GoMarketMe creator program** | Creators earn 10% of Plus sales they drive. | Plus is $14.99 a year, so a creator earns about $1.50 per sale. No data on creator results. Probably needs their SDK in the app (not verified). | Low. Use their free match list as leads for #6 and #2 instead. | Free to browse | proposed: browse only |

## Kept / dropped
(none yet)
