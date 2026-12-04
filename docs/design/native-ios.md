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

## Next (in order)

1. Native first-run: pick your pass, then turn on alerts, over the Powder tab. Today the website's welcome shows
   the first time a web tab opens (screenshot 4).
2. Native "Get alerts" toggle on the resort screen (today it opens the web resort page, which has the button).
3. Crews native: the crew's pick, who's in, and "Share to group chat" as the main action.
4. Links inside web pages to `/resorts/<slug>` open the native resort screen.
5. Motion polish: numbers count up, a snowfall effect on big storms, matched-geometry from row to resort.
6. App icon and App Store screenshots from the new screens, then the featuring nomination.

## How to run the preview

1. In this worktree: `bin/rails server -p 3200` (copy `storage/development.sqlite3` from main first).
2. `cd mobile && npx cap sync ios`, then set `server.url` in `ios/App/App/capacitor.config.json` (not in git) to
   `http://localhost:3200/`.
3. Build the App scheme for an iOS 26 simulator, then launch with `SIMCTL_CHILD_SNOWWAY_BASE=http://localhost:3200`
   (and optionally `SIMCTL_CHILD_SNOWWAY_OPEN=/resorts/alta` to open a screen). Debug builds only.
