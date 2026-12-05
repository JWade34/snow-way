# Native iPhone screens (branch `native-ios`, for Justin's review)

Started 2026-12-04. Goal: an app that feels made for the iPhone, so Apple's editors can feature it this season
and it's a real design award candidate later. Nothing here ships until Justin approves it.

Screenshots (iPhone 17 Pro simulator, iOS 26, local data): `docs/design/native-ios-preview/`.

## What changed

- **Native tab bar** (iOS 26 Liquid Glass): Powder, Near me, Crew, Plan, Alerts. Powder and Near me are native
  SwiftUI. Crew, Plan and Alerts still show snowway.app in the one shared web view, which moves into whichever web
  tab is open (push, haptics and the app plugin all keep working).
- **Powder** (native): pass chips (saved for Siri and the widgets too), a hero card for the week's #1 with a bar
  per day, the ranked list with daily bars, search, pull to refresh, a quiet-week state and an offline state.
- **Resort forecast** (native): the 7-day number up top with the same verdict line as the share cards ("Call in
  sick?"), 3-day, 14-day, last 48 hours and current temperature, a 14-day snow chart with a Mid/Summit switch,
  day by day with sky icons and temps, "Get powder alerts", "Places to stay" (in-app Safari sheet), "Send to crew"
  (share sheet), and a link to the full web page for hourly, snow report and trip planning.
- **Near me** (native): resorts within 300 miles ranked by snow, with miles. Asks for location only when tapped.
- **Accessibility**: Dynamic Type everywhere, VoiceOver labels on every row, card and chart bar.
- **Site**: builds that send `SnowWayTabs` in the user agent skip the web tab bar. Older app builds are unchanged.
- **Feed**: `/api/app/powder?daily=1` adds a bar per day (limit up to 50); new `/api/app/resorts/:slug/forecast`.
- **App target now needs iOS 17** (was 16). The widgets already needed 17. Justin to confirm.

## Round 2 (2026-12-04 evening)

- **Native welcome** on first launch: what SnowWay does, your pass, then a soft ask with a sample notification built
  from this week's real top resort, then iOS's prompt. The website's welcome no longer shows in 2.0 builds.
- **Native powder alerts** on the resort screen: one tap turns them on (or off) with no web page. It uses the same
  `/push_subscriptions` endpoint as the website (the `X-SnowWay-Native` header stands in for the browser token) and
  tells the website, so its own buttons show "on".
- **Crew tab is native:** a card per crew with this week's pick, who's in, and "Share to group chat" as the main
  button. Tapping a crew opens its full page; "Start a crew" opens the web form. Crews come from the cookies the app's
  web view already keeps, through the new `/api/app/crews` feed.
- **Resort links on web pages open the native forecast** in the same tab, with a native back button.
- **Motion:** the big number rolls up, cards sink a little when pressed, falling snow on big-storm weeks (off with
  Reduce Motion), and haptics on pass picks, tab changes and alerts.
- **Featuring nomination draft:** `docs/design/featuring-nomination-presidents-day.md`.

## Still to do

1. Justin reviews it in the Simulator and marks up changes.
2. Test on a real iPhone (notifications only work on a device), including a notification tap with the app closed.
3. Version 2.0 build, TestFlight, then App Store review. Re-shoot the store screenshots from the live build.
4. Later: native trip planning (Plan tab), native Alerts settings, Apple Watch refresh to match.

## How to run the preview

1. In this worktree: `bin/rails server -p 3200` (copy `storage/development.sqlite3` from main first).
2. `cd mobile && npx cap sync ios`, then set `server.url` in `ios/App/App/capacitor.config.json` (not in git) to
   `http://localhost:3200/`.
3. Build the App scheme for an iOS 26 simulator, then launch with `SIMCTL_CHILD_SNOWWAY_BASE=http://localhost:3200`.
   Debug-only switches for screenshots: `SNOWWAY_OPEN=/resorts/alta` (or `/crew`), `SNOWWAY_SKIP_WELCOME=1`,
   `SNOWWAY_WELCOME_STEP=1`, `SNOWWAY_DEMO_CREWS=<token>,<token>`.
