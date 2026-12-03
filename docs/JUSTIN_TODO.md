# Justin's to-do list for Snow Way

Claude keeps this file current. Newest items at the top of each section. Check things off as you go.
Last updated: 2026-12-03

## Do now (highest payoff first)
- [ ] **Wikidata description (1 minute).** Log in as Powderchaserrr, open Q142069934, set the English description to: `free website and app ranking ski resorts by forecast snowfall`.
- [ ] **Apple: confirm the new D&B address.** Apple emailed 12/2 that D&B changed Fast City LLC's address. Check the D&B profile shows the iPostal1 PMB, then use "Submit an address change" in that email (or developer.apple.com/contact > Membership and Account) with the PMB exactly as D&B lists it. Then check App Store Connect > Business: the trader (DSA) contact address and the tax form address should be the PMB too, never the home address. Then tell Claude: Google Play was waiting on the same D&B change.
- [ ] **Ship iOS 1.0.3 for the new App Store keywords (about 20 minutes).** Keywords only change with a new version. The Xcode project is already 1.0.3 (build 4); nothing else in the app changed. 1) Run docs/app-store-submit-checklist.md. 2) Archive and upload in Xcode. 3) In App Store Connect, add version 1.0.3, pick build 4, paste the keywords and the new description (first line "Find the ski resort getting the most snow, on your pass.") from docs/app-store-listing.md (keywords: 99 characters, starts `epic,ikon,indy`), What's New: "Small updates and fixes.", Add for Review. Or archive and upload, then say "submit 1.0.3" and Claude does the App Store Connect part in Chrome.
- **iOS 1.0.2 approved and released 2026-12-01.** App growth work is tracked in docs/app-store-growth-plan.md (Status section): event, header/search images, 3 custom pages and 2 featuring nominations went to Apple today. Old note: It replaced 1.0.1 (pulled from review) and includes the Apple permission fix, Duo screenshots (7, no "free" slide) and the native updates. When Apple approves it, tell Claude: it turns on the "Open in the SnowWay app" button (universal links). If rejected, paste the message to Claude.

- [ ] **Brand is now SnowWay (one word, 2026-11-30).** 1) Wikidata Q142069934: log in as Powderchaserrr (then tell Claude, or do it yourself): English label to `SnowWay`, keep `Snow Way` and `snowway.app` under Also known as. 2) Instagram @snowway.app display name to SnowWay. 3) App Store name becomes "SnowWay: Ski Snow Forecasts" with version 1.0.1 (the app shells in mobile/ already say SnowWay).
- [ ] **App Store, 2 small things.** 1) If Railway still has `APNS_ENV`, delete it (the live app uses production push). `APP_STORE_ID` is set (links verified live 2026-12-01). 2) Attach the approved header and search images (Asset Library) to the main product page and the 3 custom pages in App Store Connect, or say "attach the art" and Claude does it in Chrome.
- [ ] **Unblock the cloud routines (2 minutes, only you can do this).** Every Monday loop (11/9, 11/16, 11/23) and the 11/20 El Nino/Epic update stopped in seconds because the cloud environment blocks the sites they need. Go to claude.ai/code → Environments → **Default** → network access and add `snowway.app`, `www.cpc.ncep.noaa.gov` and `www.epicpass.com` (or allow all). The Dec 1 fact recheck and the Thursday loops starting Dec 3 will fail the same way until then.
- [ ] **Send the 8 round-2 powder study pitches (10 minutes).** Drafts are in your jm inbox (Steamboat Pilot, Crested Butte News, JH News&Guide, The Bulletin, Unofficial Networks, Whiteout podcast, Visit Big Sky, GetSkiTickets). Read each, tweak the first line, send. Log in docs/outreach/2026-11-backlink-campaign.md. Six more outlets only take contact forms (listed in that doc).
- [ ] **Tonight: turn on powder alert notifications (1 minute).** In Claude Code, type `! bin/setup-push-keys`. It makes the notification keys and saves them to Railway without printing them. Railway redeploys, and a "Turn on notifications" option appears under every powder alert form and on snowway.app/app. Run it only once.
- [ ] **Tips (5 min, Stripe).** 1) In Stripe, rename the product on the existing footer Payment Link (it was "lift ticket") to "Hot chocolate". 2) Make a second Payment Link, "Après round" (suggest $20, or let the customer choose). 3) In Railway set `TIP_APRES_URL` to it, and optionally `TIP_APRES_PRICE=$20` / `TIP_HOT_CHOCOLATE_PRICE=$5` so the price shows on the buttons. The tip buttons are live on the footer, /about, emails and after turning on alerts.
- [x] **Android push is on (2026-11-28).** Firebase key saved to Railway as `FCM_SERVICE_ACCOUNT_JSON`, checked against Firebase, live for the Android app. First real notification test happens on a real Android phone (Play internal testing once the account is open).
- [ ] **Google Play: waiting on D&B to send the new address to Google (2026-12-02).** D&B public directory shows the PMB mailbox now, but Google Payments (FAST CITY LLC profile > Settings > Organization address > Change address) still shows the old home address on "Confirm your D-U-N-S info". Do NOT click Confirm until it shows 6705 W Highway 290 Suite 607 PMB 1096 (that address becomes public on Google Play). Check every day or two; optionally call D&B: "public directory is updated but Google's D-U-N-S lookup for 065801887 still returns the old address, please push it to Google." Then finish Play signup on justin@superdupr.com (saved through developer name "SnowWay"; next: select FAST CITY LLC payments profile).
- [ ] **Ideas to research after the app build (Claude):** partnerships/integrations with ski tracking apps like Slopes (and similar), their affiliate or referral programs, and the best marketing avenues for app exposure. Web push powder alerts are built (see above); the iPhone App Store build comes next.
- [ ] **Get Snow Way mentioned where AI tools look (about 6 hours this week).** Work through `docs/outreach/2026-11-29-ai-citation-mentions-plan.md` in order: read each subreddit's self-promo rules first (Claude can't open Reddit), post the 3 drafted Reddit answers when a storm hits, send the roundup pitches (uGOsnow and SlopeLab first), sign up free on Qwoted and Featured, and email the 30 widget targets. Drafts are ready; you send. Log sends in `docs/outreach/2026-11-backlink-campaign.md`.
- [ ] **Search Console: request indexing, about 10 a day (Claude does it in Chrome, say "index the next batch").** 11/25: Christmas page and open-now. 11/29: /new-england, /when-do-ski-pass-prices-go-up, /guides/best-time-to-book-a-ski-trip, /ski-pass-blackout-dates, /ski-resort-opening-dates, Christmas in Vail, Breckenridge, Lake Tahoe (Aspen, Park City, /powder-report and /ski-resorts/new-england were already indexed). 12/2: /snowway-vs-opensnow, /snowway-vs-onthesnow, /app (recrawl), /bike-parks/whistler, closest-ski-resort-to dallas, houston, austin, san-antonio, atlanta, orlando, tampa; quota hit on miami (do it first next). Already indexed: /best-ski-apps, /night-skiing-in-michigan, closest-to texas and florida. Then the night-skiing-in-<state> pages. Before that: /when-does-it-snow-in-colorado and /white-christmas-odds (new 11/29), then the 60-URL list in docs/seo/internal-links-2026-11-29.md; older list: the 9 best-time-to-ski-in-<state> pages, Epic Day Pass, both gift guides, then docs/seo/not-indexed-2026-11-09.md.
- [ ] **Reply to Jim Steenburgh (optional, 1 minute).** The powder study now uses measured USDA SNOTEL station data, as he suggested. Suggested reply: "Thanks Jim, I really appreciate the straight answer. That's exactly what I needed to hear. We rebuilt it on measured SNOTEL station data: snowway.app/powder-day-odds"
- [ ] **Decide 7 weak station matches (2 minutes).** Breckenridge, Jackson Hole, Keystone, Mt. Baker, Northstar, Telluride, Winter Park have a station on a different slope or pass. Claude recommends leaving them as model estimates. Details: docs/seo/snotel-rebuild-review.md.

- [ ] **Backlink outreach: send 5 to 10 emails a day (15 minutes a day).** Everything is in `docs/outreach/2026-11-backlink-campaign.md`: 50 lodges, shops and clubs near the top resorts (start with the "warmest" ones that already show snow info), 30 press contacts, 15 podcasts, 16 directories, and drafts in your voice with follow-ups. Personalize the first line, send from your own inbox, log replies in the table at the top. Say "make Gmail drafts" and Claude will create them for you to review and send. Links from other sites are the biggest thing holding rankings back.
- [ ] **Read one "where to stay" page (5 minutes).** New for 25 resorts, e.g. snowway.app/resorts/vail/where-to-stay. You know Vail, Breck, Park City and Mammoth best: if a neighborhood note is off, tell Claude and it gets fixed. A line of your own advice per resort makes these much stronger.
- [ ] **Resorts you've ridden (2 minutes, no writing).** snowway.app/admin → **Resorts I've ridden** → check them all off. Then whenever you have 5 minutes, **Paste / dictate** one resort per line ("Alta: skiers only, best snow in Utah."; lines starting with "-" become tips). Open each draft, fix it, check **Publish**. Start with Vail, Breckenridge, Park City, Mammoth, Jackson Hole, Whistler. First-hand takes are the one thing no competitor can copy.
- [ ] **AvantLink: website verified, in staff review (2026-11-06).** When approved, apply to evo, Backcountry and other ski shops inside it (REI is on Impact, skip it here) and send Claude your website ID plus each merchant ID. The Monday growth email lists every pending application until it is wired in.
- [ ] **Set up the rest of the Snow Way profiles (Instagram is done).** Exact names, bios, images and order are in `docs/social-profiles.md`: Facebook Page first (needed for auto-posting), then Reddit, YouTube, Pinterest, X, TikTok, Bluesky. Send Claude each URL so it goes in the site schema. This is what makes Google stop confusing "Snow Way" with Sno-Way plows.
- [ ] **REI (via Impact): application in review (submitted 2026-11-05).** When approved: create a link, add it on Railway as `REI_IMPACT_LINK` (or send it to Claude). If declined, reapply once Search Console shows traffic.

## When you have time
- **Before the next iOS build (and by April 2027 at the latest): update macOS to Tahoe 26.6 or newer, then install Xcode 27 from the Mac App Store.** Your Mac is on macOS 15.8, and Xcode 27 needs Tahoe. Every upload made with the older Xcode gets the ITMS-90725 warning email, and from April 2027 Apple refuses them. 1.0.2 (build 3) is fine as is.
- **Bike parks (live 11/29):** write 3 short "my take" notes from your bike shop years (what to rent vs bring, first bike park day mistakes, sizing). Only what you write goes on the site.
- **Bike affiliate programs:** apply in AvantLink to bike merchants (Trek, Competitive Cyclist, Backcountry) so bike gear links can earn more than the REI/Amazon search links do now. Claude can switch the links over once you're approved.
- **Bike parks to check by hand** (their sites blocked our checks, so they have no page yet): Jiminy Peak, Whiteface, Snow King, Apex. Also confirm Gore, Canaan Valley and Tremblant really have no lift-served biking. Tell Claude what you find.

- [ ] **Build in public: "Snow Way Build Log" series.** Plan, first 10 episodes and tracker in `docs/social/build-in-public.md`. One Build Log every Friday is the minimum. Say "give me this week's build log" for the numbers and moments.

- [x] **AI citation tracking: on (2026-11-08).** Claude copied the Perplexity and OpenAI keys from the hub to Snow Way on Railway. First check runs Sunday 9pm MT; results at snowway.app/admin/ai and in the Monday email.

- [ ] **Turn on Instagram/Facebook auto-posting (about 15 minutes, Claude walks you through it).** The queue is already built and filling up at snowway.app/admin/social (daily snow report story, tips Mon/Wed/Sat, weekly report Thursday). Steps: 1) make a "Snow Way" Facebook Page and link @snowway.app to it, 2) developers.facebook.com → create a Business app (stays in development mode, no Meta review needed for your own accounts), 3) generate a long-lived Page token with Instagram publishing permissions, 4) set `META_ACCESS_TOKEN`, `IG_USER_ID` and `FB_PAGE_ID` on Railway yourself. Until then you can post from the queue by hand.

- [ ] **Amazon Associates** (affiliate-program.amazon.com). About 3%, good for small stuff (hand warmers, wax, socks). Add the tag on Railway as `AMAZON_ASSOCIATE_TAG` or send it to Claude. Amazon closes accounts without 3 sales in 180 days (you can reapply), so do this after traffic picks up.
- [ ] **Discover Cars** (discovercars.com/affiliate). "Rent a 4x4" buttons are already on every resort page. Send Claude your ID.
- [ ] **Skyscanner** (via Impact). Lowest payout per click; do it last. Send Claude your link format.
- [ ] **Gear closet.** snowway.app/admin → Gear closet. Log what you own with private notes; check "Show on /what-i-ride" for anything you'd recommend. The public page appears once one item is public.
- [ ] **Send Claude your real tips** (voice memo transcripts or bullets): Vail local tips, South America trip (resort pages and the Chile/Argentina guide are waiting; that traffic peaks June to September), family and first-trip advice.
- [ ] **Backcountry guides need your eye.** Read /guides/backcountry-skiing, /guides/splitboarding, /guides/avalanche-safety-gear. One or two lines from you would make them stronger. If anything feels off on safety, tell Claude and it comes down.
- [ ] **Confirm photo rights.** The night snowstorm shot and the Mammoth Lakes sign look professionally shot. Tell Claude a name for credit, or say "remove".
- [ ] **Rental delivery partners.** Email Ski Butlers and Black Tie Ski Rentals using template 4 in `docs/outreach/templates.md`.
- [ ] **A few skiing (not snowboarding) photos**, plus any at recognizable resorts.

## Every week (Thursday)

- [ ] Open snowway.app/powder-report (a new snapshot is archived every Thursday at 7am MT).
- [ ] Post it to one or two subreddits. A ready-to-paste draft (title, body, regional version, image link) lands in your inbox Thursday 7:15am MT. Rotate: r/skiing, r/snowboarding, r/COsnow, r/skiing_utah, r/icecoast.
- [ ] Pitch the week's top resorts to two or three local outlets in the snowiest region (template 2).
- [ ] Send the widget pitch to five ski clubs, lodges, or rental shops (template 3).

## Every month

- [ ] Google Search Console → Performance: note top queries and pages; tell Claude about any surprises.
- [ ] Ask Claude to "run the ChatGPT citation check" (same five questions each month; baseline in `docs/geo-checks/2026-11-06.md`: not cited yet, as expected for a new site).
- [x] Bing checked 11/29: IndexNow working (10.5K URLs submitted), sitemap read 11/27 (1.0K URLs). Fixed Bing's "limited crawl capacity" warning: crawl rate set to fastest all day, and IndexNow now resubmits only resorts with snow coming (all resorts Mondays). Bing AI Performance: Copilot cited Snow Way 167 times since early November. Remaining Bing warning: too few inbound links from quality sites (see docs/outreach/2026-11-29-ai-citation-mentions-plan.md).

## Done
- [x] Growth system upgraded (2026-11-25): UX check on every page change (phone + desktop screenshots), weekly conversion and AI-citation steps in the Monday loop, earlier signup boxes on long pages, 9 new "best time to ski in <state>" pages, resort pages say whether they're open
- [x] Amazon tag confirmed: one Associates account with two tracking IDs, `snowway-20` (Snow Way) and `yournextchair-20` (Your Next Chair). Make sure snowway.app is in the account's website list (2026-11-25)
- [x] El Nino guide updated from NOAA's Nov 12 ENSO update and Nov 19 winter outlook (2026-11-25)
- [x] Epic Pass $1,245 / Epic Local $959 from Vail's 11/16 release; holiday pages, open-now, blackout dates, Epic Day Pass live (2026-11-24)
- [x] Opening dates rechecked from sources: Copper, Mt. Rose, Loveland and Banff Sunshine opened; Breckenridge moved to Nov 11; Brian Head postponed; Monday loop now refreshes them weekly through December (2026-11-10)
- [x] Station gaps rechecked: Ski Cooper added (59 resorts measured). Aspen, Breck, Telluride, Winter Park, Keystone, Mammoth, Jackson Hole, Sun Valley, Bachelor and Whitefish still have no trustworthy station (2026-11-10)
- [x] Powder study, month pages and best-time pages rebuilt on measured USDA SNOTEL station data (58 western resorts); resorts without a station shown as labeled model estimates; best-resorts lists stay on the model so each list compares like with like (2026-11-10)
- [x] Sent the 16 data-study pitches and 6 travel-page link drafts (2026-11-09)
- [x] Wikidata item Q142069934 created with statements (website, official site, skiing / ski resort / weather forecasting, US, English, 2026); linked from the site schema (2026-11-06). Add Instagram/Reddit profiles to it once they exist.
- [x] Stay22 Spark turned off (2026-11-07). Lift stays on for booking links; the site guard against auto-links stays in place.
- [x] Growth tracking (2026-11-06): Google Search Console connected, daily sync, affiliate clicks and signups tracked by page, admin Growth tab, Monday 7am report email
- [x] Admin password set; Google and Bing connected; growth loop scheduled (Mondays + peak-season Thursdays) with its key in the Default cloud environment (2026-11-06)
- [x] Private admin (2026-11-06): resorts-ridden checklist, dictate/paste importer, gear closet, subscriber list with CSV download
- [x] International "snow around the world" section on where-is-it-snowing; Chamonix and La Parva elevations corrected (2026-11-06)
- [x] Tested the welcome email and Powder Calendar (2026-11-06)
- [x] Worldwide (2026-11-05): 35 international resorts (Japan, the Alps, Chile, Argentina, Australia, New Zealand), country pages, and Skiing in Japan / the Alps / Chile and Argentina guides
- [x] Phase 4 shipped (2026-11-05): Lake Tahoe, Summit County, and Southern California region pages; "ski resorts near me" page (location stays in the browser); backcountry skiing, splitboarding, and avalanche safety gear guides
- [x] Stay22 set up (AID `snowway`); lodging map live on all resort pages (2026-11-05)
- [x] Mailing address for email footers (Fast City LLC, Austin) — added to every email (2026-11-05)
- [x] Summit vs mid-mountain: show both, mid-mountain headline (2026-11-05)
- [x] Resend account, API key on Railway, DNS verified (2026-11-05). Welcome emails and powder alerts are live.
- [x] Sent snow photos (2026-11-05)
- [x] Tested the Powder Calendar download in production (2026-11-05)
- [x] Submitted sitemap to Google Search Console and Bing (2026-11-05)

---

## Affiliate programs: what each pays and where the links go

Rates and terms come from third-party directories unless marked official. Confirm them in each dashboard when you're approved.

| Program | Network / how to join | What you earn | How you get paid | Where it shows on the site | Turns on with |
|---|---|---|---|---|---|
| **Stay22** (hotels, Airbnb-style rentals) | stay22.com | Share of the booking site's commission (Stay22 says it starts at 30%); bloggers report about $6–11 per booking | Via Tipalti. PayPal, direct deposit, or eCheck once you reach $100; wire at $500. You request a payout monthly | Lodging map on every resort page, under "Book Your Trip" | `STAY22_AID` (no code needed) |
| **REI** | AvantLink | About 5%, 15-day cookie | AvantLink pays monthly via Tipalti (ACH, PayPal, or international transfer) after the merchant pays; reported $25 minimum | All gear links in guides and size calculators | `AVANTLINK_WEBSITE_ID` + `AVANTLINK_REI_MID` (no code needed) |
| **evo** | AvantLink | About 5%, 30-day cookie | Same as REI | Added alongside REI | Tell Claude once approved |
| **Other ski shops** (UtahSkis, The Peak, Sun & Ski, Christy) | AvantLink / own programs | Listed at about 7–10% | Varies | Brand guides and gear guides | Tell Claude which approve |
| **Skyscanner** (flights) | Impact | Reported 20–50% of Skyscanner's revenue per booking; low per click | Impact pays monthly; reported $50 minimum | "Flights" button on resort pages | Tell Claude your link format |
| **Discover Cars** (rental cars) | Direct or Travelpayouts | Reported as a share of Discover Cars' profit per rental; long cookie | Monthly, PayPal or wire; reported $200 minimum | "Rent a 4x4" button on resort pages | Tell Claude your ID |
| **Amazon Associates** | Amazon | About 3% for sports and outdoors | Monthly direct deposit or gift card | Small accessories in guides | Tell Claude your tag |
| **Ski Butlers / Black Tie** | Direct outreach | Negotiated | Negotiated | Resort pages in their delivery areas | After a deal |

**How the money flows:** someone reads a snow report or a guide → clicks a lodging, gear, flight, or car link → books or buys within the cookie window → the program records your commission → it's approved after the stay or the return window → paid monthly once you pass the minimum. Lodging is usually the biggest earner per click (multi-night ski-town stays); gear brings steady small amounts.

**Rules Claude follows for every link:** marked `rel="sponsored"`; affiliate guides carry a disclosure at the top; snow rankings are never paid; no "we tested" claims.
