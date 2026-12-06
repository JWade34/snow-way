# SnowWay iOS 2.0 (build 6): submit checklist run

Run 2026-12-06 against `docs/app-store-submit-checklist.md` (same file on main and native-ios). Code checked on branch
`native-ios` at 2cf8122 in `.claude/worktrees/native-ios` (read only: nothing edited, staged or committed). Paths below
are relative to that worktree. `mobile/ios/App` is shortened to `ios/`.

**Totals: 7 PASS, 6 FAIL, 7 NEEDS JUSTIN.**

**Status after the 12/6 merges to main:** #12, #13 and #17 are fixed by Justin's 0ec1695 (What's New and review notes for
2.0). #7 is fixed on main (Welcome says "No account needed." and drops "updated every 6 hours"). The listing description
now says 365 resorts without the 6-hour promise. Still open: #5 (Alerts tab soft ask button says "Turn on powder alerts";
Justin's call whether it reads as a pre-permission screen) and #1 (Xcode update, not blocking).

## Before Justin archives

| # | Item | Result | Evidence |
|---|---|---|---|
| 1 | Xcode is the newest release | FAIL | `xcodebuild -version` = Xcode 26.3 (17C529) on macOS 15.8. Xcode 27 needs Tahoe 26.6+. Uploads still go through with an ITMS-90725 warning until April 2027 (JUSTIN_TODO.md:44). **Fix:** update macOS, install Xcode 27, re-archive. Not blocking for 2.0 today. |
| 2 | MARKETING_VERSION and build number in every target | PASS | `ios/App.xcodeproj/project.pbxproj`: `MARKETING_VERSION = 2.0` and `CURRENT_PROJECT_VERSION = 6` in all 10 configs (app, widget, notification service, watch, watch widget; e.g. lines 1002, 1016). Highest earlier build is 5 (RUNNING_LIST.md:92). |
| 2b | Version 2.0 exists in App Store Connect | NEEDS JUSTIN | Only visible in App Store Connect. |
| 3 | `npx cap sync ios` run, simulator build compiles | PASS | `ios/App/capacitor.config.json` matches `mobile/capacitor.config.json` key for key (plus packageClassList). Release simulator build: `** BUILD SUCCEEDED **` (DerivedData and SPM checkouts in scratchpad `ios-build/`, 12 warnings, all Cordova/Capacitor WKProcessPool deprecations). I didn't run `cap sync` because it writes into the tree. The build included your uncommitted PlanView.swift edit (DEBUG only). |
| 4 | New entitlements or capabilities listed | PASS | No entitlement changes vs main (`git diff main...HEAD -- '*.entitlements'` is empty). `ios/App/App.entitlements`: push, applinks:snowway.app, time-sensitive, group.app.snowway (all already approved in 1.x). Info.plist changes vs main: adds `NSAllowsLocalNetworking` (Info.plist:5-9, harmless, only for local dev) and drops `UIMainStoryboardFile`. `aps-environment` is `development` in the file; the App Store export switches it to production. |

## The app itself

| # | Item | Result | Evidence |
|---|---|---|---|
| 5 | Every pre-permission screen has one "Continue" button, no "Not now" | FAIL | Welcome step 3: one "Continue" (WelcomeView.swift:229-239). Near me card: "Continue" (NearMeView.swift:277). **But** the Alerts tab soft ask, shown before iOS has asked, has a sample alert and a button labeled "Turn on powder alerts" that goes to the system prompt (AlertsView.swift:183-196). **Fix:** label it "Continue" while permission is `.notDetermined` (or drop the example card and keep it as a plain toggle). The resort button "Get <resort> powder alerts" (ResortDetailView.swift:427) is an in-context action, not a pre-prompt screen, so it can stay. |
| 6 | Permissions asked in context; app works after "Don't Allow" | PASS | Location only from the Near me card or picker (NearMeView.swift:59,69,281); after a no it uses a time-zone guess and shows a Settings button (NearMeView.swift:81,118,273-279). Notifications: welcome finishes either way (WelcomeView.swift:233-236); Alerts tab shows "Open Settings" when denied (AlertsView.swift:169-178); resort button shows a denied message (ResortDetailView.swift:228,449). |
| 7 | No price or "free" claims in screens Apple may treat as metadata | FAIL | Welcome says "Free, no account." (WelcomeView.swift:129 and :150). :150 also still says "updated every 6 hours", the promise dropped in f7c4c21. **Fix:** change both to "No account needed." and drop "updated every 6 hours". |
| 8 | Tip jar: US storefront only, Stripe in Safari, unlocks nothing; matches notes | PASS | Storefront from StoreKit (SnowWayPlugin.swift:46-51); `[data-tip-jar]` hidden unless storefront is USA (app/javascript/pwa.js:158-161); tip links skip the in-app browser (pwa.js:107); never on Android (app/views/shared/_tip_jar.html.erb:4). Founding Member buy button is inside `data-tip-jar` too (app/views/pages/founding_member.html.erb:25-26; _footer.html.erb:123). Review notes cover both (docs/app-store-listing.md:186-187). |
| 9 | Walk the app on a phone: welcome, each tab, a resort, crew create and leave, alerts | NEEDS JUSTIN | Needs a device or simulator run. Check that the crew create, crew leave (CrewDetailView.swift:505-528) and alert flows work on build 6. |

## Metadata and screenshots

| # | Item | Result | Evidence |
|---|---|---|---|
| 10 | No price words in screenshots, name, subtitle, keywords, promo text | PASS | Name "SnowWay: Ski Snow Forecast", subtitle "Snow Report & Powder Alerts", keywords (99 chars), 2.0 promo text (165 chars) have no price words (docs/app-store-listing.md:101-107,119-126). I opened all six 6.9" 2.0 screenshots, the iPad alert shot and the Watch shot: no price words. |
| 11 | Every screenshot set checked image by image, Asset Library included | NEEDS JUSTIN | Files are ready at the right sizes: `docs/store-assets/app/ios2/` 6.9" 1320x2868, 6.3" 1206x2622, Duo outer 1398x2034, Duo inner 2007x2853, iPad 13" 2064x2752 (6 each); Watch 416x496; header 3840x1646; search results 3840x2560. Only App Store Connect shows what's actually attached, and whether the old 1.x Asset Library items still say anything stale. |
| 12 | What's New only lists live things | FAIL | No 2.0 What's New text exists in docs (grep of docs/). **Fix:** use the draft below. |
| 13 | App Review notes match the app | FAIL | docs/app-store-listing.md:188 still says "The app shows snowway.app's own pages plus native features". In 2.0 every tab is native (AppShell.swift:5-9,33-38). :185 says "make a crew", but the button says "Start a crew" (CrewsView.swift:124). The notes don't mention the welcome notification step or Near me location. The Founding Member line is there (:187). **Fix:** use the notes below. |

## Maximize reach

| # | Item | Result | Evidence |
|---|---|---|---|
| 14 | Header, search asset, all screenshot sizes, promo text, keywords | PASS | Assets as in #11. Keywords 99/100, no repeats of name or subtitle words (listing.md:126). Promo text is 2.0-specific (listing.md:107). No app preview video exists, so none is needed. Attach in App Store Connect when you submit. |
| 15 | In-App Events, Custom Product Pages, PPO | NEEDS JUSTIN | CPPs (Ikon, Epic, Ski Crews) and the Christmas and MLK events are done (app-store-growth-plan.md:21-47). Still to do: the Presidents' Day event plus nomination by Jan 15, and the icon PPO test after 2.0 is live (listing.md:111). |
| 16 | Google Play listing | NEEDS JUSTIN | Play is still waiting on D&B. 2.0 is iOS only. |
| 17 | What's New is a reason to update; listing links to snowway.app | FAIL | Marketing URL is https://snowway.app/app (listing.md:163). What's New is missing (same as #12). |

## After submitting

| # | Item | Result | Evidence |
|---|---|---|---|
| 18 | "Waiting for Review" with the right version, build and items | NEEDS JUSTIN | App Store Connect only. |
| 19 | Update docs/JUSTIN_TODO.md | NEEDS JUSTIN | Do it after the submit. |

## Other things I found (not on the checklist)

- **Description is out of date** (listing.md:134). It says "214 ski resorts" and "every 6 hours". The site now lists
  365 resorts (RUNNING_LIST.md:88), and the 6-hour promise was dropped. Change the first line before submitting 2.0,
  for example: "Find the ski resort getting the most snow, on your pass. SnowWay ranks every ski resort by the next 7
  days of forecast snow, and backs it with 10 winters of measured snow data. Free, no account." (The description is the
  one place "Free" is allowed.) The About page (app/views/pages/about.html.erb:2,20) also still says "every 6 hours".
- **App Privacy label may be out of date.** listing.md:192 says Usage Data is "not linked". Since 12/4, app activity is
  tied to one profile once someone gives an email (listing.md:65), and 2.0 sends native events with an install ID that
  is shared with the web view (NativeGrowth.swift:5-7). If that ties to the email-based ID, Apple's label should say
  Usage Data and Identifiers are **linked**. Check the answers in App Store Connect.
- The privacy manifest (`ios/App/PrivacyInfo.xcprivacy`) declares no collected data types. 1.x passed the same way,
  and App Store Connect's label is what users see. No change needed unless Apple asks.
- Precise location goes to the server only as a search (`lat`/`lng` in NativeData.swift:217-218). Rails filters
  `lat` and `lng` out of logs (config/initializers/filter_parameter_logging.rb:7), so "It isn't saved" (Info.plist:65) holds.
- The first alert anyone turns on also turns on the Thursday Powder Report push (NativeAlerts.swift:44-49). It's
  forecast content, not a promotion, and it's easy to turn off on the Alerts tab. Fine under 4.5.4, but don't put
  deals into it.
- WelcomeView.swift:4 says "Each step can be skipped". That's no longer true. Only a comment, no user impact.

## Draft What's New (2.0)

> SnowWay 2.0 is rebuilt for iPhone.
> • Five tabs: Powder, Near me, Crew, Plan and Alerts
> • A 14-day snow chart for every resort. Drag across it, switch to summit, and see the forecast hour by hour
> • Powder alerts with one tap, and all your alerts in one place
> • Near me works before you share your location. Pick a ski town or a resort to search from
> • Plan finds the best resort for your dates, for you or your whole crew
> • Crews: see where you can all ski this week and who's in
> • Liquid Glass on iOS 26

## Draft App Review notes (2.0)

> SnowWay is free and needs no account. Everything works without signing in.
> First launch: three short welcome screens. The last one has a single Continue button that opens the iOS notification prompt. The app works the same if you choose Don't Allow.
> Location: on the Near me tab, tap Continue on the card to see the iOS location prompt. Without location, the tab uses a city guessed from the time zone, or a place you pick.
> Notifications: open any resort and tap "Get <resort> powder alerts". A welcome notification arrives right away. The Alerts tab lists alerts and settings.
> Widgets: Powder Now and My Resort. Siri: "Where's the powder in SnowWay?". Apple Watch app included.
> Ski crews: tap the Crew tab, tap "Start a crew", and share the link.
> Tip jar: on the US storefront only, an optional "Buy me a hot chocolate" link opens Stripe in Safari, as allowed for US apps under guideline 3.1.1(a). It's hidden on other storefronts. It unlocks nothing in the app.
> Founding Member: on the US storefront only, an optional link opens a one-time Stripe checkout in Safari, as allowed for US apps under guideline 3.1.1(a). It's hidden on other storefronts. Today it unlocks nothing in the app; members get SnowWay Pro when it launches.
> The five tabs are native screens. Some pages opened from them (guides, places to stay) show snowway.app. Native features: notifications, widgets, Siri, Live Activities, Watch.

(Apply the #5 fix first, or the Alerts tab line should say "Turn on powder alerts" instead.)

## Uncommitted changes in the native-ios worktree (read only, as of this run)

`git -C .claude/worktrees/native-ios status --short`:

```
 M mobile/ios/App/App/Native/PlanView.swift
?? docs/store-assets/app/.DS_Store
?? docs/store-assets/share-previews/
```

- `PlanView.swift`: +3 lines, DEBUG only (`SNOWWAY_PLAN_WHEN` env var for screenshots). It has no effect on a Release build.
- `docs/store-assets/share-previews/`: 6 new PNGs (crew-card, mt-baker, save-image-square, save-image-story, vail,
  whistler-blackcomb). Not committed yet.
- When this run started, NearMeView.swift and WelcomeView.swift showed as modified. You committed them during the run
  as 2cf8122 ("Permission pre-prompts: one Continue button"). This check covers that commit.
- The branch is 87 commits ahead of main and not merged.
