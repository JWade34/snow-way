# Justin's to-do list for Snow Way

Claude keeps this file current. Newest items at the top of each section. Check things off as you go.
Last updated: 2026-12-31

## Today (from the growth lead, Thu 12/31)

The growth lead agent writes this section every morning at 6:30 (brief: docs/marketing/briefs/2026-12-31.md).
Goal: 137 of 1,000 (App Store data through 12/23). The deadline is today and we missed it.
**Traffic:** 139 visitors Wednesday, last 7 days up 37%. **Signups:** 5 in 7 days, that's the weak spot.
- [ ] **Before 7:30 AM MT: hold the Thursday email and fix two facts (2 min).** It will say Mountain High leads with 54", but the weather service expects heavy rain there first, then about 12 to 20". Our Tahoe page also says 10 of 10 resorts are open again: yesterday's closure fix covered 12/30 only, and at least 3 are closed today. Open Claude Code and say "do the URGENT item in focus.md, and hold the Thursday email until Mountain High is fixed". If it already went out, just ask for the fix.
- [ ] **Send 3 press drafts (3 min):** FOX5 Las Vegas, 8 News Now, Nevada Globe.
- [ ] **Pick a January goal, and yes or no to #37 (3 min).** Suggested: 95 email subscribers by 1/31 (we have 49). #37 shows the pruned pages to ChatGPT and Bing again, still hidden from Google.

Also waiting:
- [ ] **New ideas #48 to #52, plus #32 to #34 and #43 to #47: approve or skip (5 min)** in docs/marketing/opportunities.md.
- [ ] **#40, MLK crew ask:** missed today's email. Say yes by Wed 1/6 and it goes in the 1/7 one.
- [ ] **ChatGPT ad: decide whether to launch it.** Justin doesn't think it was ever turned on (12/28), and no visit carries an ad tag.
- [ ] **#49, App Store nomination for Presidents' Day (10 min, by 1/15).** Replaces MLK, which is likely too late for Apple. Text is in opportunities.md.
- [ ] **Search Console > Indexing > Pages (5 min).** Tell Claude the indexed count by day since 12/8 and the top "why not indexed" reasons. Only you can see this.

<!-- RECOVERY START (owned by bin/google-recovery) -->
## Google recovery (updated daily)
**1/1:** No new Google numbers: last night's page check hit Google's rate limit. The latest is still 12/31: 55 of our 293 main pages re-read since the cleanup, and only the homepage got in. Today's move: the forecast scorecard, built on a branch for you to review.
- [ ] **Post the Bluesky note to John Mueller (3 min).** Mueller is answering questions over the holiday, so today is a good day. Text is ready in docs/growth/recovery-outreach.md, #1. Paste the link back to Claude so the daily run can read replies. The other two messages are there too, if you have time. Skip any you already sent.
- [ ] **Talk through 2 resorts you've ridden (10 min):** what you'd tell a friend about each. Claude writes them up.
<!-- RECOVERY END -->

## Do now (highest payoff first)
- [ ] **Google recovery: send the 3 messages to Google (20 min).** Search Console feedback, a post to John Mueller on Bluesky, a help community post. Text is in docs/growth/google-recovery-2026-12.md, "Plan from 12/31". Skip any you already sent.
- [ ] **Dictate your resort notes (works now, 12/22).** "Clean it up" runs on the OpenAI key already on Railway, so there is nothing to set up. Go to /admin/resorts, tick every resort you've ridden, open one, tap the mic on your phone keyboard and ramble. Clean it up turns it into your take and tips using only what you said. Read it, fix anything off, tick Publish, Save. These first-hand notes are the strongest proof of quality we can show Google. Start with places Google already shows us for: Mammoth, Jackson Hole, Vail, Park City, Breckenridge, the Tahoe resorts.
- [x] **Google recovery: Request indexing is automatic again (12/22).** bin/index-daily runs at 10:00 and 15:00 in your Chrome and requests the 293 core pages, best first, until Google's daily limit (about 10). It had failed every day 12/12 to 12/22 (it used a signed-out browser); fixed. Keep the Mac awake and Chrome open at those times. Results: ~/.config/snowway/index-done.log.
- [x] **iPhone 2.3 (build 13) and Android 2.2.0 (code 7) submitted 12/22 by Claude.** iPhone: Waiting for Review, releases automatically. Android: in review, full rollout. New: one-tap weekend trip on the crew screen, "Who's coming?" name step before sending a trip, invite first for a crew of one, share-sent tracking (trip_share_sent, crew_invite_sent in PostHog). Also carries the Control Center snowflake fix. Nothing for you to do.
- [x] **Control Center "Where's the powder" button showed blank (found 12/22).** Since 2.0 it used our custom peak symbol, which Control Center doesn't draw. Claude switched it back to the snowflake. Ships with the next iPhone build (13). After updating, remove and re-add the button if it still looks blank.
- [x] **iPhone 2.2 (build 12) approved 2026-12-21** (Apple email, submission 0dd5d91c). Auto-release is on, so it goes live on its own; the store can take up to 24 hours to show it (Apple lookup still said 2.1 right after). Submitted earlier the same day: Where-first Plan tab and the new trip page. Releases automatically after approval. Same day: the old "Pick the best weekend to go" screenshot was swapped for a new "Plan the whole trip" one (iPhone, Duo, iPad), and 2.2 was resubmitted. Google Play got the same new screenshot; its review restarted with the 2.1.0 release and icon. Nothing for you to do.
- [ ] **Fri 12/18: look at Google Ads with Claude.** Play Console offers "$500 on Google Ads". Read the offer terms first (spend needed, end date), then pick where it points: iPhone app, Android app or the website. Compare against the ChatGPT ad numbers.
- [ ] **ChatGPT ad: not launched as far as we know (corrected 12/31; this list said live since 12/16).** If you launch it: test the SnowWay agent first, US and Canada only, and set a calendar pause about 17 days later ($25 a day on the $500 credit, then it bills the card). Ignore the old Dec 24 and Jan 2 reminders.
- [x] **Spring Break In-App Event submitted 12/17 by Claude** (Waiting for Review, event id 6848941203) plus its New Content nomination (Mar 1). Apple emails when review is done.
- [ ] **Every morning: send the press pitches in jm Drafts (3 to 5, ready by 7 AM MT).** The growth lead drafts them from docs/marketing/press-targets.md. Each links one page we're pushing (region, city or resort). Skim, edit anything that sounds off, send. Started 12/13 (10 sent).
- [x] **Accept Apple's updated agreement (2 min):** App Store Connect > Business. Until then Apple won't let us make new custom product pages (the keyword-targeted Snow Forecast, Ski Tracker and Trips with Friends pages).
- [ ] **AlternativeTo (5 min, then Claude fills it).** Make a free account at alternativeto.net, open "Suggest new application", and tell Claude. Claude fills it in as an OpenSnow alternative. SaaSHub, Indie Hackers and Uneed are done 12/13.
- [ ] **Get the first 10 App Store ratings (10 min of texts).** The iPhone app has 0 ratings in the US (Apple lookup, 12/11). Text the friends in your crews: "Could you rate SnowWay in the App Store? Takes 10 seconds." Once ratings exist, /app shows star ratings to Google on its own (the AggregateRating code is already there), and ratings also lift App Store search rank. Real ratings only.
- [ ] **Make a free Apple Ads account (10 min):** ads.apple.com > Get Started, with the same Apple ID as App Store Connect. You don't need to run an ad. It unlocks Apple's own App Store search popularity scores, so Claude can check the keyword shortlist in docs/aso-keyword-research-2026-12.md before 2.1 goes in.
- [x] **Ship iPhone 2.1 (build 11, 15 min):** Submitted 12/12 12:32 AM, Waiting for Review, releases automatically when approved. in Xcode, Product > Archive, then Distribute > App Store Connect. On the 2.1 version page (subtitle, keywords and What's New are already saved), pick build 11, then Add for Review and Submit. Claude ran the pre-archive checks 12/12: version 2.1 and build 11 in all 10 targets, simulator build clean. Or archive and upload, then tell Claude, and Claude picks the build and submits. The In-App Events and the 5 new custom product pages are already submitted and don't wait on this.

- [x] **Android 2.0 is live on Google Play (approved 2026-12-09, same day).** Build 2.0.0 (5), new listing and screenshots. Code merged into main.
- [x] **Plus on Android is live (2026-12-10).** Merchant account set up (Justin). Claude made the 3 products in Play Console, all Active: yearly $14.99 with a 7-day free trial for new subscribers, founding lifetime $39.99, Trip Pass $4.99 (US prices; Play set the other countries).
- [ ] **Google Play, 4 small things left (about 10 min).**
  1) [x] **Bank account verified (12/10).** Google can pay out now.
  2) [x] **15% fee: enrolled 2026-12-09.**
  3) [x] **Data safety and location declaration sent (12/9, submission 5, in review).**
  4) **Content rating.** Policy > App content > Content rating still shows Dec 4. Edit, same answers as before, but **Yes to digital purchases**. Submit.
- [x] **Send the 3 Google Play custom listings for review.** Done 12/10. Play Console > Publishing overview > "Submit 6 changes for review". Claude made Ski Crews, Ski Tracker and Powder Alerts on 12/9 (details in docs/app-store-listing.md).
- [ ] **Google Play numbers in /admin/growth (~12/16, 1 min).** Play Console > Download reports > Statistics. Once a report shows under Installs, click "Copy Cloud Storage URI" (gs://pubsite_prod_rev_...) and paste it to Claude, who sets PLAY_REPORTS_BUCKET on Railway. The Firebase service account already has the read-only reports permission (checked 12/9). No reports existed yet on 12/9.
- [x] **Website shipped 2026-12-09:** /app says the Android app has the tracker, crews and widgets; /plus says Plus is on Android.
- **Pass widget outreach (12/7):** first 5 are drafted in jm Drafts (12/8, see Today). For the rest, open `docs/outreach/2026-12-pass-widget-outreach.md`, send the top 5 first from your own inbox (personalize the <PAGE THEY HAVE> line). Mark Status in the table when sent. Each embed or link is a local, relevant backlink.
- [ ] **AvantLink: denied 12/11 for low traffic (application 1697369).** Reapply around 3/1/2027, or sooner if Search Console shows clear growth. Before reapplying, Claude checks traffic and backlinks. If a ski shop invites you directly, reply to AvantLink's denial email with the shop's invite and they will look again.
- [ ] **Instagram: approve the drafts in Metricool (1 min each).** Metricool > SnowWay brand > Planning. Drafts never publish on their own; that's why Instagram brought 0 visits 12/6 to 12/9. Claude added 2 on 12/10: the storm call (Oregon, today 4 PM) and "Where it's dumping this week" (Fri 8 AM). Open each, check it, then Schedule. Time zone fixed from Europe/Madrid to Denver (the old 4 PM posts were really 8 AM).
- [x] **Founding membership: no Stripe needed (decided 12/10).** Founding members now buy the $39.99 Founding lifetime in the iPhone or Android app (Plus for good). /founding-member sends people to the stores. The $19 web version is retired.
- [x] **Next iOS build: App Review notes.** Not needed anymore: the app no longer links to a Stripe founding checkout (12/10).
- [x] **Email open and click tracking set up (2026-12-04):** Resend webhook, `RESEND_WEBHOOK_SECRET` on Railway, links.snowway.app tracking domain (DNS verified). First events show in /admin/growth Email health after the next email goes out.
- [x] **App Store privacy answers updated (2026-12-04):** all 5 data types linked to the user, none used for tracking. Last step if not done yet: add Analytics as a purpose on Email Address.
- [x] **Round 4 link pitches, Ryan's reply and the 11 white Christmas follow-ups sent (2026-12-04).** Watch for replies; 28 more targets in docs/outreach/2026-12-04-link-targets.md.
- [ ] **Open-Meteo commercial plan (Standard, about $29/mo per their blog; check open-meteo.com/en/pricing).** Their free API is for non-commercial use only, and SnowWay earns money (affiliates, Plus). Every forecast on the site and apps comes from it. Subscribe, then paste the API key on Railway as OPEN_METEO_API_KEY and tell Claude (the app then switches to customer-api.open-meteo.com).
- [ ] **Not urgent since 12/10 (Friday catch-up added). Do at about 60 subscribers: Resend Pro ($20/mo, superdupr team).** The free plan's 100-a-day cap is shared by every project on that team, and Thursday's report alone nearly fills it. Upgrade in Resend > Settings > Billing. No SnowWay change needed after. /admin/growth now has an "Email health" box (sends, stragglers, delivery results).
- [ ] **Send the welcome note from Justin (2 minutes).** Rewritten 12/4 as a real welcome (who you are, what they'll get, a few links, opt-out in the small print). Read it at snowway.app/admin/subscribers, type `send`, click Send. Do it before any promo email.
- [ ] **App Store Connect keys.** Revoke the old key 929T7PRKN4 and delete its .p8 file. Save the new key WC275TJAXH in your password manager. Keep AuthKey_C959ZYWCP5.p8 (push notifications).
- [ ] **Wikidata description (1 minute).** Log in as Powderchaserrr, open Q142069934, set the English description to: `free website and app ranking ski resorts by forecast snowfall`.
- [ ] **Apple: confirm the new D&B address.** Apple emailed 12/2 that D&B changed Fast City LLC's address. Check the D&B profile shows the iPostal1 PMB, then use "Submit an address change" in that email (or developer.apple.com/contact > Membership and Account) with the PMB exactly as D&B lists it. Then check App Store Connect > Business: the trader (DSA) contact address and the tax form address should be the PMB too, never the home address. Then tell Claude: Google Play was waiting on the same D&B change.
- [x] **iOS 1.0.3 approved and live (2026-12-04, released 18:49 UTC).** New keywords and description first line are on the App Store. Watch App Store impressions and search downloads on /admin/growth over the next 2 weeks to see if the keywords help.

- [ ] **Brand is now SnowWay (one word, 2026-11-30).** 1) Wikidata Q142069934 (with the description item above): English label to `SnowWay`, keep `Snow Way` and `snowway.app` under Also known as. 2) Instagram @snowway.app display name to SnowWay. (The App Store name is done.)
- [x] **iPhone 2.0 submitted 2026-12-08 10:49 AM, approved the same day** (build 10, with Plus Annual, the SnowWay Plus group, Trip Pass and founding lifetime in one submission). Set to release automatically when approved. When Apple answers: if approved, tell Claude (Presidents' Day featuring nomination is next, due Jan 15); if rejected, paste the message to Claude. Later, when you raise the yearly price: "keep the current price for existing subscribers".
- [ ] **App Store, 2 small things.** 1) Delete `APNS_ENV` on Railway (checked 12/4: it's still set to `development`, so every iPhone push tries Apple's test server first and then retries production; pushes work, just slower). `APP_STORE_ID` is set (links verified live 2026-12-01). 2) Attach the approved header and search images (Asset Library) to the main product page and the 3 custom pages in App Store Connect, or say "attach the art" and Claude does it in Chrome.
- [ ] **Tips (5 min, Stripe).** 1) In Stripe, rename the product on the existing footer Payment Link (it was "lift ticket") to "Hot chocolate". 2) Make a second Payment Link, "Après round" (suggest $20, or let the customer choose). 3) In Railway set `TIP_APRES_URL` to it, and optionally `TIP_APRES_PRICE=$20` / `TIP_HOT_CHOCOLATE_PRICE=$5` so the price shows on the buttons. The tip buttons are live on the footer, /about, emails and after turning on alerts.
- [x] **Android push is on (2026-11-28).** Firebase key saved to Railway as `FCM_SERVICE_ACCOUNT_JSON`, checked against Firebase, live for the Android app. First real notification test happens on a real Android phone (Play internal testing once the account is open).
- [ ] **Google Play: in review since 2026-12-04** (restarted 5pm to include the deletion URL https://snowway.app/delete-my-data and Terms https://snowway.app/terms). Production 3 (1.0.2), 177 countries. Wait for Google's email (1 to 7 days); app links verified. After approval: tell Claude, who sets up Play stats (bucket) and checks the pre-launch report.
- [ ] **Google Play stats on the Growth tab (built 12/4, needs setup).** 1) Play Console > Download reports > Statistics: click "Copy Cloud Storage URI" (starts gs://pubsite_prod_rev_). 2) Railway: set PLAY_REPORTS_BUCKET to that value. 3) Done 12/4: Firebase service account added in Play Console (Active, bulk reports). The bucket URI only appears once Play writes its first monthly report, about a week after launch; Claude grabs it then. Then admin > Growth > Android app > Sync now. Play's first files show up 3 to 7 days after launch.
- [ ] **Data deletion requests** go to support@snowway.app. To do one: `bin/rails "data:delete[their@email.com]"` (dry run), then with CONFIRM=yes, then delete the printed PostHog person, then reply.
- [ ] **Ideas to research after the app build (Claude):** partnerships/integrations with ski tracking apps like Slopes (and similar), their affiliate or referral programs, and the best marketing avenues for app exposure. Web push powder alerts are built (see above); the iPhone App Store build comes next.
- [ ] **Get Snow Way mentioned where AI tools look (about 6 hours this week).** Work through `docs/outreach/2026-11-29-ai-citation-mentions-plan.md` in order: read each subreddit's self-promo rules first (Claude can't open Reddit), post the 3 drafted Reddit answers when a storm hits, send the roundup pitches (uGOsnow and SlopeLab first), sign up free on Qwoted and Featured, and email the 30 widget targets. Drafts are ready; you send. Log sends in `docs/outreach/2026-11-backlink-campaign.md`.
- [ ] **Search Console: request indexing, about 10 a day. Automatic since 12/5:** `bin/index-daily` runs at 10am and 3pm on your Mac (launchd `app.snowway.index-daily`) and needs the Mac awake with Chrome open. Queue `~/.config/snowway/index-queue.txt` (71 URLs on 12/5, new content-log pages jump the line), results in `~/.config/snowway/index-done.log`. History: 12/5: /when-does-it-snow-in-washington, night-skiing-in california, oregon, idaho, montana, maine, massachusetts, north-carolina; quota hit on virginia (do it first next). 12/4: /ski-forecast-this-weekend, /when-does-it-snow-in-utah, /when-does-it-snow-in-lake-tahoe, /closest-ski-resort-to-miami, night-skiing-in pennsylvania, new-york, ohio, washington, new-hampshire, wisconsin, minnesota; quota hit on california (do it first next). Already indexed: /when-does-it-snow-in-colorado, /white-christmas-odds, night-skiing-in utah and vermont (and michigan). Next: night-skiing-in virginia, tennessee, indiana, british-columbia, alberta, ontario, quebec, then the 60-URL list in docs/seo/internal-links-2026-11-29.md; older list: the 9 best-time-to-ski-in-<state> pages, Epic Day Pass, both gift guides, then docs/seo/not-indexed-2026-11-09.md.
- [ ] **Reply to Jim Steenburgh (optional, 1 minute).** The powder study now uses measured USDA SNOTEL station data, as he suggested. Suggested reply: "Thanks Jim, I really appreciate the straight answer. That's exactly what I needed to hear. We rebuilt it on measured SNOTEL station data: snowway.app/powder-day-odds"
- [ ] **Decide 7 weak station matches (2 minutes).** Breckenridge, Jackson Hole, Keystone, Mt. Baker, Northstar, Telluride, Winter Park have a station on a different slope or pass. Claude recommends leaving them as model estimates. Details: docs/seo/snotel-rebuild-review.md.

- [x] **Send 4 follow-ups on Dec 9 or 10 (2 min). Done early: Marissa and Emily got theirs 12/5, Ken Mahan 12/7 (jm Sent).** In your jm Drafts, each a reply in its thread: Ken Mahan (Globe), Marissa Vigevani, Emily Pike. (Skip Tevin here: he replied 12/7, his next touch is 12/11 in the outreach tracker.) The reason is real: the new New England snow study (snowway.app/when-does-it-snow-in-new-england).
- [ ] **Uneed launch (2 min, your call).** Listing is saved. Free queue launches 9/2/2027; $39.99 picks a date and guarantees a lifetime dofollow link. If yes, pick a day after Product Hunt (e.g. Tue 12/22). SaaSHub (approved 12/16) and Indie Hackers (live) are done.
- [x] **Round 5 link pitches: 20 emails sent 12/5.** Still to paste (if not done): 7 contact-form messages to paste from `docs/outreach/2026-12-05-round5.md`. Fix the NBC5 subject first (it says Adirondack; the page covers VT, NH, ME). Bing flagged too few quality links; these are the fix.
- [ ] **Backlink outreach: send 5 to 10 emails a day (15 minutes a day).** Everything is in `docs/outreach/2026-11-backlink-campaign.md`: 50 lodges, shops and clubs near the top resorts (start with the "warmest" ones that already show snow info), 30 press contacts, 15 podcasts, 16 directories, and drafts in your voice with follow-ups. Personalize the first line, send from your own inbox, log replies in the table at the top. Say "make Gmail drafts" and Claude will create them for you to review and send. Links from other sites are the biggest thing holding rankings back.
- [ ] **Read one "where to stay" page (5 minutes).** New for 25 resorts, e.g. snowway.app/resorts/vail/where-to-stay. You know Vail, Breck, Park City and Mammoth best: if a neighborhood note is off, tell Claude and it gets fixed. A line of your own advice per resort makes these much stronger.
- [ ] **Resorts you've ridden (2 minutes, no writing).** snowway.app/admin → **Resorts I've ridden** → check them all off. Then whenever you have 5 minutes, **Paste / dictate** one resort per line ("Alta: skiers only, best snow in Utah."; lines starting with "-" become tips). Open each draft, fix it, check **Publish**. Start with Vail, Breckenridge, Park City, Mammoth, Jackson Hole, Whistler. First-hand takes are the one thing no competitor can copy.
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
- [x] Cloud routines unblocked (network set to full 11/25); the Monday and Thursday loops run again (a Utah data study shipped from one on 12/4)
- [x] Round-2 powder study pitches sent 11/10; widget emails and SnowBrains 11/24; round 3 (12 Tahoe and Colorado pitches) 12/3
- [x] Notification keys (VAPID) set on Railway; web push powder alerts are live
- [x] 12/4: /ski-forecast-this-weekend live; signup forms moved higher on resort, state and home pages; promo bar smarter; Email health and App engagement on /admin/growth; iOS 1.0.3 submitted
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
