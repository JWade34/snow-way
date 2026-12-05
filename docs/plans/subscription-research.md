# SnowWay subscription research

Researched 2026-12-05. Every fact below comes from a page fetched that day. Where a page shows a date, it is listed. Where I could not confirm something, it says so.

Scope: a cheap subscription (about $1.99/month plus an annual, maybe a limited "founding member" lifetime). The main paid feature would be an on-mountain tracker on iPhone and Apple Watch that saves to Apple Health, plus season stats, recap share cards and a live crew map. Forecasts, alerts and crews stay free.

---

## Top findings for the decision

1. **Slopes already gives away what we planned to charge for.** Slopes' free tier includes unlimited tracking, find your friends (live location), key stats, season and lifetime overviews. It charges for 3D maps, replays, per-run analytics and live lift status. A paywall on basic tracking or the live crew map would be weaker than the market leader's free tier. [S20, S21]
2. **Ski Tracks shows the backlash risk.** New owners put core stats behind $49.99/year. Top reviews call it a "shakedown." Never move something that is free today behind the paywall. [S23]
3. **The 15% rate applies from day one.** In the Small Business Program we get 85% of every renewal, monthly or annual, from the first billing cycle. [S5, S6]
4. **A lifetime product next to subscriptions is allowed and common.** Guideline 3.1.2(a) allows subscriptions "alongside à la carte offerings." RevenueCat says 23.2% of subscription apps also sell lifetime. iSlope sells "Full Access For Life" at $99.99. [S1, S30, S25]
5. **Longer trials convert better.** RevenueCat 2026: 17 to 32 day trials convert at a 42.5% median versus 25.5% for trials of 4 days or less. Health and Fitness apps sell mostly annual plans (68% of plans). [S30]
6. **US apps may now link to web checkout.** Guidelines (updated October 16, 2026) say US storefront apps do not need an entitlement to include buttons or links to other purchase methods. The commission Apple may charge on those web sales is still being set in court. The Supreme Court hears Apple's appeal on January 11, 2027. [S1, S31, S32]
7. **Apple Watch battery is fine for a ski day on most watches.** Apple rates workout tracking at up to 10 hours (Series 12), 18 hours (Ultra 4) and 7 hours (SE 3). SE 3 is tight for a full day. [S19]
8. **Apple's Workout app now lists Downhill Skiing and Snowboarding.** I could not confirm whether it auto-detects runs or shows per-run stats. Our tracker must offer more than the built-in app either way. [S16]

---

## 1. StoreKit 2: subscriptions, offers, views, Family Sharing

### Subscription groups
- Auto-renew periods can be weekly, monthly, every 2 months, every 3 months, every 6 months or yearly. [S4, Schedule 2 section 3.8(a)]
- Products in a group are ranked. Upgrades and crossgrades start right away. Downgrades start at the end of the current period. [S4]
- One group with a monthly and an annual product fits our plan. A customer can only hold one product per group at a time, which also meets guideline 3.1.2(b) (no accidental double subscriptions). [S1, S4]

### Introductory offers (free trial)
- Three types: free trial, pay as you go, pay up front. [S7, S8]
- Free trial lengths: 3 days, 1 week, 2 weeks, 1, 2, 3 or 6 months, or 1 year. [S8]
- Eligibility: one introductory offer per customer per subscription group. Using a trial on monthly makes them ineligible on annual in the same group. [S7, S8]
- The offer shows automatically on the App Store product page for eligible users. [S8]
- In code, `Product.SubscriptionInfo.isEligibleForIntroOffer` (iOS 15+, watchOS 8+) tells us whether to show trial wording. [S9]

### Promotional offers
- For current or lapsed subscribers only. We set our own extra rules. [S10]
- They need a signature made on our server with a key from App Store Connect. [S10]
- Using an introductory offer does not affect promotional offer eligibility. [S10]

### Offer codes
- Free or discounted codes for a set time. Work for all purchase types, including non-consumables. [S11]
- Subscription codes work on iOS 14.2+. Codes for consumables and non-consumables work on iOS 16.3+. [S11]
- Up to 10 active offers at a time and 1,000,000 codes per app per quarter. Types: one-time codes, custom codes, sandbox codes. [S11]
- In SwiftUI, show the redeem sheet with `offerCodeRedemption(options:isPresented:onCompletion:)`. [S11]
- Good use for us: give codes to ski clubs, newsletter subscribers or the Founding crew.

### Win-back offers
- Free or discounted offer for churned subscribers (expired and not set to renew). [S12]
- APIs need iOS 18+ (`winBackOffers`, `Message.Reason.winBackOffer`). [S13, S14]
- Shown in four places: the App Store, the customer's subscription settings, our app, and a direct link we can email. [S12]
- In app, StoreKit shows a win-back sheet automatically at launch unless we suppress it with the Message API. `SubscriptionStoreView` also shows win-back pricing for eligible users. [S14, S15]
- Eligibility we set in App Store Connect: minimum paid time (1 to 24 months, or 3, 4 or 5 years) and time since last subscribed (1 to 24 months). [S16a]
- Limits: up to 350 win-back offers per subscription, 5 live per storefront at a time. Must run at least 3 days. The subscription must be approved by App Review first. [S16a]
- Fits our seasonal churn well. Someone who lets it lapse in April can get a cheap first month in November.

### Lifetime non-consumable next to subscriptions
- Allowed. Guideline 3.1.2(a): "Subscriptions may be offered alongside à la carte offerings." [S1]
- We must offer a way to restore restorable purchases (3.1.1). [S1]
- If we ever turn a paid feature into subscription-only, people who already paid must keep it (3.1.2(a)). Lifetime buyers must keep the tracker forever. [S1]
- `SubscriptionStoreView` only shows products in one subscription group. A lifetime product needs a `ProductView` beside it, or a custom paywall. [S2, S3]
- "Limited" founding lifetime: I found no App Store setting to cap how many units sell. We would have to pull it from sale by hand or by date. Any scarcity claim on the paywall must be true, or it risks the bait-and-switch and "manipulative practices" rules (3.1.2(a), 5.6). This last point is my reading, not an Apple statement. [S1]

### StoreKit SwiftUI views
- `SubscriptionStoreView`: shows all subscriptions in a group with names, prices and a buy button. Loads prices from the App Store. Supports custom marketing content, backgrounds and icons. iOS 17+, watchOS 10+. [S2]
- `StoreView` and `ProductView`: show any in-app products (good for the lifetime option). iOS 17+, watchOS 10+. Restore button via `storeButton(.visible, for: .restorePurchases)`. [S3]
- `preferredSubscriptionOffer(_:)` picks which offer to show when someone qualifies for several. [S15]
- `SubscriptionOfferView`: new in iOS 26. Apple's page has no description, so I could not confirm exactly what it does. [S2b]
- Our app targets iOS 17+, so all the main views work. Win-back APIs need iOS 18+.

### Family Sharing
- Lets a subscriber share with up to five family members. Works for subscriptions and non-consumables. [S6, S17]
- Turned on per product in App Store Connect. Apple's subscriptions page says this "can't be undone." [S6]
- We need to handle revoked access when someone leaves the family. [S17]
- Slopes sells Family plans as separate products ($59.99 Plus Family). That is another option. [S20]

---

## 2. Commission, Small Business Program, US link-outs

### Small Business Program
- 15% commission on paid apps and in-app purchases. [S5]
- Qualify if proceeds were up to $1 million USD in the prior calendar year, or if new to the App Store. All associated developer accounts count toward the limit. [S5]
- Must enroll. Going over $1 million in a year moves future sales to the standard rate. [S5]

### Subscriptions after year one
- Standard rate: 70% in a subscriber's first year, 85% after one year of paid service. [S6]
- Free trials and renewal extensions do not count as paid days. [S6]
- **In the Small Business Program you get 85% on every billing cycle, whether or not the subscriber has hit one year.** [S6]
- Rough math (before taxes): $1.99/month pays about $1.69. A $14.99/year plan would pay about $12.74.

### Linking out to web purchases in the US
- Current guidelines (Last Updated October 16, 2026): entitlements "are not required for developers to include buttons, external links, or other calls to action in their United States storefront apps." The ban on steering does not apply on the US storefront. [S1, 3.1.1(a) and 3.1.3]
- Background: on April 30, 2025 the district court found Apple in contempt and barred any commission on link-out purchases. [S33]
- The Ninth Circuit affirmed most of that but sent the fee question back to the district court to decide what, if any, commission Apple may charge. On April 28, 2026 it refused to pause that work. Apple stopped collecting link-out commissions in 2025. [S31]
- Supreme Court docket 25-1311: cert granted June 30, 2026, limited to Question 1 (the civil contempt standard). A stay was denied August 13, 2026. Set for argument January 11, 2027. [S32]
- **Could not confirm** whether the district court has set a link-out fee as of today. Treat today's zero fee as temporary.
- What it allows: a US button in the app that opens our own web checkout (Stripe, say), next to Apple IAP. Our "app stays in app" rule still applies. Open it in the in-app sheet.
- Practical note: web sales need our own account system, refunds, receipts, and entitlement sync to the app. At $1.99 that cost probably outweighs the 15% saved. Better as a later test for annual or lifetime.

---

## 3. Review Guidelines that apply

All from App Store Review Guidelines, Last Updated October 16, 2026. [S1]

### 3.1.2 Subscriptions
- **(a) Ongoing value.** Subscriptions must give ongoing value. The period must be at least seven days. It must be available on all of the user's devices where the app runs. That means a subscription bought on iPhone must also unlock the Watch app. Examples Apple lists include "apps that offer consistent, substantive updates" and "cloud support."
- Users must get what they paid for without extra tasks (no "share to unlock").
- Free trials are allowed by entering the trial in App Store Connect.
- Tricking users into subscribing or bait-and-switch gets the app removed and can cost the developer account.
- **(b)** Upgrades and downgrades must be seamless. No accidental double subscriptions.
- **(c)** Before asking someone to subscribe, clearly say what they get for the price. Meet Schedule 2 of the Developer Program License Agreement.

### Schedule 2, section 3.8(b): required disclosures [S4]
The paywall must "clearly and conspicuously" show:
- Title of the subscription.
- Length of the subscription.
- Price, and price per unit if relevant.
- Links to our Privacy Policy and Terms of Use, reachable inside the app.

Section 3.8(c): we must deliver the service for the whole period as marketed, or Apple can refund the user at our cost.

### Dark patterns
- Developer Code of Conduct (section 5.6): apps must never "trick them into making unwanted purchases," "raise prices in a tricky manner," "charge for features or content that are not delivered," or "engage in any other manipulative practices." [S1]
- Apple's own subscriptions guidance favors a metered or freemium approach with prompts tied to context. [S6]
- In practice: show the renewal price as clearly as the trial, never hide the close button, no fake countdowns.

### 5.1.1 Privacy
- A privacy policy link is required in App Store Connect and inside the app. It must list what data we collect, how, all uses, third-party sharing, and how to delete data. [S1]

### 5.1.3 Health and HealthKit
- Health data may not be used or shared for advertising, marketing or data mining. It may only be used to improve health management or for health research, and then only with permission. [S1]
- We must disclose the specific health data we collect. [S1]
- Do not write false or inaccurate data into HealthKit. Do not store personal health information in iCloud. [S1]
- 5.1.1(vi): HealthKit data may not be used for marketing or advertising, including by third parties. 5.1.2: no targeted ads based on health data. [S1]
- 2.5.1: HealthKit must be used for health and fitness and integrate with the Health app. Say so in the app description. [S1]
- Inference for us: do not mix any HealthKit-derived data into affiliate, ad or email targeting. Keep tracker data that came from HealthKit out of PostHog event properties.

---

## 4. HealthKit for snow sports

### Workout types
- `HKWorkoutActivityType.downhillSkiing`: iOS 10+, watchOS 3+. [S18a]
- `HKWorkoutActivityType.snowboarding`: iOS 10+, watchOS 3+. [S18b]
- `HKWorkoutActivityType.snowSports`: a catch-all (sledding, snowmobiling). Not for skiing. [S18c]
- Calories for skiing and snowboarding come from Apple Watch sensors. [S18a]

### What Apple Watch does automatically
- During `downhillSkiing` and `snowboarding` sessions, the system creates a segment event per run, a `distanceDownhillSnowSports` sample at the end of each run, and motion pause and resume events between runs. [S18d]
- Each run segment has average speed, max speed, slope grade and elevation descended in its metadata. [S18d]
- Sessions do not keep running in the background while paused (on the lift). Apple says to use the pause and resume events to pause our own location tracking. [S18d]
- That doc says "Apple Watch Series 3." I could not confirm it still applies to all later models, though it is the documented behavior.

### Building the workout
- `HKWorkoutSession`: watchOS 2+, and iPhone from iOS 17. On iPhone, heart rate needs an external sensor. [S18e]
- `HKLiveWorkoutBuilder`: watchOS 5+, and iOS 26+ on iPhone. So a full live workout on iPhone alone needs iOS 26. [S18f]
- Mirroring from Watch to iPhone: `startMirroringToCompanionDevice` (watchOS 10+). The iPhone app launches in the background to receive it. Good for a live crew map fed from the watch. [S18g]
- Routes: `HKWorkoutRouteBuilder` (iOS 11+, watchOS 4+). Add Core Location points as they come in, then finish the route after saving the workout. Need permission for both `HKWorkout` and `HKWorkoutRoute`, plus location permission. [S18h, S18i]
- Apple Watch runs one workout session at a time. If another starts, ours ends. [S18e]
- Apple's rules for workout UI: make start and stop obvious, show clearly that a workout is running, and either auto-save or offer a clear save or discard. [S18j]

### Privacy and entitlement
- Add the HealthKit capability in Xcode. On iOS this adds HealthKit to required device capabilities. [S18k]
- `NSHealthShareUsageDescription` (read) and `NSHealthUpdateUsageDescription` (write) are required, or the app crashes on the permission request. The watch app needs them too. [S18l, S18j]
- Users grant each data type separately. Apps cannot tell when read access was denied. [S18l]
- HealthKit data stays on device, encrypted when locked. Writes still work while locked. [S18l]

### What Apple's own Workout app offers
- Apple's list of Workout app types includes "Skiing (Cross Country/Downhill)" and "Snowboarding." Page published May 14, 2025. [S16]
- **Could not confirm** whether the built-in app auto-detects runs, counts runs or shows per-run speed and vertical. Apple's 2018 newsroom post about ski tracking named third-party apps (Slopes and others), not the Workout app. [S17b]
- So a free Workout app session already gives calories, heart rate and a Health entry. Our value must be runs, vertical, resort context, season stats, share cards and crew.

### Battery
- Apple publishes Apple Watch battery ratings (tests July and August 2026, outdoor run with GPS, no iPhone) [S19]:
  - Series 12: up to 10 hours of workout tracking.
  - Ultra 4: up to 18 hours, 25 hours in Extended Workout, 45 hours in Max Extended Workout.
  - SE 3: up to 7 hours.
- A 6 to 7 hour ski day fits Series and Ultra. SE 3 is tight. Cold also drains batteries, but I found no Apple figure for cold.
- Apple's skiing guidance (pause location during lift rides using motion events) is the main documented power saver. [S18d]
- For long watch sessions, Apple warns that sustained high CPU use can make the system end an extended runtime session. [S18m]
- I found no Apple battery guidance specific to iPhone GPS over a full day.

---

## 5. Competitors

Prices are US App Store or the company's own page, fetched 2026-12-05.

| App | Free tier | Paid | Price | Trial | Lifetime |
|---|---|---|---|---|---|
| **Slopes** (Breakpoint Studio LLC, not "Breakout") [S20, S21] | Ad-free. Unlimited tracking, find friends (live location), key stats and summaries, snow conditions, season and lifetime overviews, trip planning | Plus: 3D and offline resort maps, replays and per-run analytics, live lift and trail status at 60+ resorts. Explore: terrain overlays, heatmap, route planner | Plus $34.99/yr. Plus Family $59.99. Explore $79.99/yr. Explore Family $139. Day pass $3.99. 7-pass bundle $11.99. No monthly | 7 days | None listed |
| **OpenSnow** (Cloudnine Weather) [S22, S22b] | Forecast for current location only | Base: forecasts anywhere, local experts, maps. Premium adds custom alerts, satellite, forecast range | Base $49.99/yr. Base Family (4) $89.99. Premium $99.99/yr. Premium Family $179.99 | 5 days, no card required | None |
| **Ski Tracks** (Fitness & Sports apps SRL) [S23] | Tracking. Core stats now marked "Premium Feature" per reviews | Stats, community, friends map | Weekly $4.99. Yearly $49.99 | "If offered" (length not stated) | None |
| **Ski Tracks Lite** [S24] | Same publisher | Same | Weekly $4.99. Seasonal $39.99. Yearly $49.99 or $69.99 | Not stated | None |
| **iSlope** (Appipe) [S25] | Not checked in detail | Premium | Weekly $7.99 or $9.99. Annual $19.99, $29.99 or $59.99 | Not stated | **Full Access For Life $99.99** |
| **EXA Ski Tracker** [S26] | Free with ads | Premium | Monthly $0.49. Annual $1.99. "Go Premium" $1.99. Remove Ads $0.99 | Not stated | "Go Premium" may be one-time. Could not confirm |
| **Ski Tracker & Snow Forecast** (LW Brands) [S27] | Free | Pro | Pro Subscription $4.99 (period not shown) | Not stated | Tips $0.99 and $2.99 |
| **Carv** (Motion Metrics) [S28] | App is free. Needs Carv hardware | AI ski coaching | One in-app item at $99.99. Pricing page returned 404, so I could not confirm current membership pricing | Could not confirm | No |
| **OnTheSnow** (Mountain News) [S29] | Snow reports, forecasts, trail maps, new "SkiGPT" | App Store lists no in-app purchases | Free | n/a | n/a |

Takeaways:
- The going rate for a good tracker is about $35/year (Slopes Plus). Weekly plans at $5 to $10 are the "aggressive" end and draw bad reviews.
- No major competitor sells a monthly plan. A $1.99 monthly would be unique and cheap. An annual at $14.99 to $19.99 would undercut Slopes Plus by half.
- Only iSlope clearly sells lifetime, at $99.99.
- Slopes' free tier is the real bar. Our paid tier must offer things Slopes charges for or does not have: Health-linked season recap cards, crew-wide stats and share images tied to our forecasts and powder alerts.

---

## 6. Benchmarks (RevenueCat State of Subscription Apps 2026)

Source: RevenueCat, "State of Subscription Apps 2026." Over 115,000 apps and more than $16 billion in revenue. [S30]

### Annual vs monthly mix
- Health and Fitness: 68% of plans sold are annual. 59% of category revenue comes from annual plans.
- Across all apps, annual has lost share: 41.4% of subscriptions last year, 33.6% this year.
- Annual plans appear on 28% to 44% of paywalls. Two-plan paywalls are 41% to 60% of paywalls in most categories.
- 23.2% of apps sell subscriptions plus lifetime. 63.5% sell subscriptions only.

### Trials
- Trial to paid, median: 25.5% (4 days or less), 37.4% (5 to 9 days), 42.5% (17 to 32 days).
- Yet short trials are growing: 46.5% of trials are now 4 days or less.
- Cancellations on day 0: 55.4% for 3-day trials, 39.8% for 7-day, 35.7% for 14-day, 31.1% for 30-day.
- 80% to 89% of trials start on the day of install (Health and Fitness 82.1%).
- Health and Fitness has the lowest share of apps with no trial (18.3%). 59% mix trial and non-trial options.
- Download to trial: most non-gaming categories 5% to 6%.

### Conversion and value
- Download to paid by day 35: 2.6% median for North American developers. Top quartile above 5.6%.
- Hard paywall apps earn about 9 times more per install by day 14 ($2.32) than low-priced freemium apps.
- Health and Fitness realized value per payer: $24.23 after one month, $35.64 after one year (median).
- Low-priced apps: $6.67 per payer after month one, $10.69 after year one.

### Retention
- After one year: yearly plans retain 20% to 40% (median), monthly 6% to 14%, weekly 1% to 2%.
- Low-priced apps retain better on yearly plans: 36% (low) vs 26% (mid) vs 23% (high).
- First annual renewal median: 23% to 40%. Second: 44% to 64%. Third: 56% to 70%.

What this suggests for us (my reading):
- A cheap annual should be the default choice on the paywall. Monthly is there to anchor the annual as a deal.
- Our sport is seasonal. Monthly subscribers will likely cancel in spring. Win-back offers each November fit that pattern.
- A 7 to 14 day trial tied to a first ski day beats a 3-day trial that ends before the trip.

---

## Could not confirm

- Whether the district court has set a fee for US link-out purchases after the April 2026 remand.
- Whether Apple's Workout app auto-detects runs or shows per-run stats for Downhill Skiing and Snowboarding.
- What `SubscriptionOfferView` (iOS 26) does. Apple's page has no description.
- Whether auto run segments apply to every Apple Watch model (docs say Series 3).
- Carv's current membership pricing (pricing page 404). OpenSnow and Slopes were confirmed.
- Ski Tracks, iSlope and EXA trial lengths, and whether EXA's "Go Premium" is lifetime.
- Any Apple figure for cold-weather battery loss or iPhone-only full-day GPS.
- Any App Store control that caps how many lifetime units sell.

---

## Sources

- [S1] App Store Review Guidelines, Last Updated October 16, 2026. https://developer.apple.com/app-store/review/guidelines/
- [S2] SubscriptionStoreView. https://developer.apple.com/documentation/storekit/subscriptionstoreview
- [S2b] SubscriptionOfferView. https://developer.apple.com/documentation/storekit/subscriptionofferview
- [S3] StoreView and ProductView. https://developer.apple.com/documentation/storekit/storeview and https://developer.apple.com/documentation/storekit/productview
- [S4] Apple Developer Program License Agreement, Schedule 2 section 3.8. https://developer.apple.com/support/terms/apple-developer-program-license-agreement/
- [S5] App Store Small Business Program. https://developer.apple.com/app-store/small-business-program/
- [S6] Auto-renewable subscriptions (85% after one year, Family Sharing, paywall guidance). https://developer.apple.com/app-store/subscriptions/
- [S7] Implementing introductory offers in your app. https://developer.apple.com/documentation/storekit/implementing-introductory-offers-in-your-app
- [S8] Set up introductory offers (App Store Connect Help). https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-introductory-offers-for-auto-renewable-subscriptions
- [S9] isEligibleForIntroOffer. https://developer.apple.com/documentation/storekit/product/subscriptioninfo/iseligibleforintrooffer
- [S10] Implementing promotional offers in your app. https://developer.apple.com/documentation/storekit/implementing-promotional-offers-in-your-app
- [S11] Supporting offer codes in your app. https://developer.apple.com/documentation/storekit/supporting-offer-codes-in-your-app
- [S12] Supporting win-back offers in your app. https://developer.apple.com/documentation/storekit/supporting-win-back-offers-in-your-app
- [S13] winBackOffers. https://developer.apple.com/documentation/storekit/product/subscriptioninfo/winbackoffers
- [S14] Message.Reason.winBackOffer. https://developer.apple.com/documentation/storekit/message/reason-swift.struct/winbackoffer
- [S15] Merchandising win-back offers in your app. https://developer.apple.com/documentation/storekit/merchandising-win-back-offers-in-your-app
- [S16a] Set up win-back offers (App Store Connect Help). https://developer.apple.com/help/app-store-connect/manage-subscriptions/set-up-win-back-offers
- [S16] Workout types on Apple Watch, published May 14, 2025. https://support.apple.com/en-us/105089
- [S17] Supporting Family Sharing in your app. https://developer.apple.com/documentation/storekit/supporting-family-sharing-in-your-app
- [S17b] Apple Newsroom, "Apple Watch Series 3 now tracks skiing and snowboarding activity," February 28, 2018. https://www.apple.com/newsroom/2018/02/apple-watch-series-3-now-tracks-skiing-and-snowboarding-activity/
- [S18a] HKWorkoutActivityType.downhillSkiing. https://developer.apple.com/documentation/healthkit/hkworkoutactivitytype/downhillskiing
- [S18b] HKWorkoutActivityType.snowboarding. https://developer.apple.com/documentation/healthkit/hkworkoutactivitytype/snowboarding
- [S18c] HKWorkoutActivityType.snowSports. https://developer.apple.com/documentation/healthkit/hkworkoutactivitytype/snowsports
- [S18d] Receiving downhill skiing and snowboarding data. https://developer.apple.com/documentation/healthkit/receiving-downhill-skiing-and-snowboarding-data
- [S18e] HKWorkoutSession. https://developer.apple.com/documentation/healthkit/hkworkoutsession
- [S18f] HKLiveWorkoutBuilder. https://developer.apple.com/documentation/healthkit/hkliveworkoutbuilder
- [S18g] startMirroringToCompanionDevice(completion:). https://developer.apple.com/documentation/healthkit/hkworkoutsession/startmirroringtocompaniondevice(completion:)
- [S18h] HKWorkoutRouteBuilder. https://developer.apple.com/documentation/healthkit/hkworkoutroutebuilder
- [S18i] Creating a workout route. https://developer.apple.com/documentation/healthkit/creating-a-workout-route
- [S18j] Running workout sessions. https://developer.apple.com/documentation/healthkit/running-workout-sessions
- [S18k] Setting up HealthKit. https://developer.apple.com/documentation/healthkit/setting-up-healthkit
- [S18l] Protecting user privacy (HealthKit). https://developer.apple.com/documentation/healthkit/protecting-user-privacy
- [S18m] Using extended runtime sessions. https://developer.apple.com/documentation/watchkit/using-extended-runtime-sessions
- [S19] Apple Watch battery information (tests July and August 2026). https://www.apple.com/watch/battery/
- [S20] Slopes on the App Store. https://apps.apple.com/us/app/id643351983
- [S21] Slopes Plus and Explore pricing page. https://getslopes.com/premium
- [S22] OpenSnow on the App Store. https://apps.apple.com/us/app/id780890907
- [S22b] OpenSnow Subscription FAQ. https://opensnow.com/subscription
- [S23] Ski Tracks on the App Store. https://apps.apple.com/us/app/id365724094
- [S24] Ski Tracks Lite on the App Store. https://apps.apple.com/us/app/id368024976
- [S25] iSlope on the App Store. https://apps.apple.com/us/app/id1640559632
- [S26] EXA Ski Tracker on the App Store. https://apps.apple.com/us/app/id1196252184
- [S27] Ski Tracker & Snow Forecast on the App Store. https://apps.apple.com/us/app/id1448220616
- [S28] Carv on the App Store. https://apps.apple.com/us/app/id1238683093 (pricing page https://getcarv.com/pricing returned 404)
- [S29] OnTheSnow on the App Store. https://apps.apple.com/us/app/id300412347
- [S30] RevenueCat, State of Subscription Apps 2026. https://www.revenuecat.com/state-of-subscription-apps/
- [S31] MacRumors, "Epic Games Wins Reversal of Stay in App Store Fee Legal Battle," April 29, 2026. https://www.macrumors.com/2026/04/29/epic-games-wins-reversal-app-store-fee-battle/
- [S32] Supreme Court docket 25-1311, Apple Inc. v. Epic Games. https://www.supremecourt.gov/docket/docketfiles/html/public/25-1311.html
- [S33] MacRumors, April 30, 2025 contempt order coverage (search result, not fetched in full). https://www.macrumors.com/2025/04/30/apple-app-store-anti-steering-injunction-violation
