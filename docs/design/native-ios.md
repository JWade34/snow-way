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

## Round 3 (2026-12-04 night): design pass for featuring and a design award

Research: the 2026 Apple Design Award for Visuals and Graphics went to Tide Guide (a nature forecast as full-screen
charts, a palette that follows the sky); Moonlitt won Interaction for its onboarding and Liquid Glass.

- **Touch the chart** (from Robinhood): drag across the snow chart on a resort, or the bars on the Powder hero card,
  and the big number becomes that day's snow, with the day's sky, temps and wind, and a light haptic tick per day.
  The far days (8 to 14) are drawn dimmer.
- **The sky matches the forecast** (from Tide Guide and Apple Weather): a heavy gray storm sky with thick snowfall,
  slate blue with light snow, deep blue with a slow sun glow on bluebird days. On the resort screen and the hero card.
- **Real Liquid Glass** on iOS 26 for cards, the facts strip and secondary buttons (plain slate before iOS 26).
- **Color rules:** cyan means snow and nothing else. Actions are white capsules. Labels are quiet white. Amber is
  only for warnings. The tab bar's selected tab is white.
- **Simpler resort header:** one big number, then one line that says when it lands ("Call in sick? Snow starts
  Monday around 2 AM."), the chart, and one glass strip for next 3 days, 14 days, last 48 hours and now.
- **Storm countdown** (from Flighty): the Lock Screen tracker counts down to when the snow starts, with a bar that
  fills over the last 24 hours, then shows "Snowing now". The Dynamic Island shows the countdown. The server now
  stores each forecast hour's Unix time and sends `startsAt`, `snowing` and `fallenIn` (all optional, so 1.x
  builds still decode).
- **Crew celebration:** a crew whose pick has 12 inches or more gets "Storm on this week's pick", a glowing number
  that springs in with a light tap, and snow in the card.
- Debug switches for screenshots: `SNOWWAY_SCRUB=4`, `SNOWWAY_SCROLL=actions`, `SNOWWAY_DEMO_STORM=alta`.

## Round 4 (2026-12-05): signature moments, accessibility, map, widgets, iPad

- **Zoom into a resort** (iOS 18+): the Powder card or a row grows into the forecast and shrinks back on swipe.
  The name, number and sky show the instant it lands (from the list), then the rest fills in.
- **Snow piles up** on storm-week cards (Powder top card, the resort's numbers strip and day list, a crew with 12″+)
  over about 5 seconds, deeper for bigger storms. It grows once; coming back keeps it. Still with Reduce Motion.
- **First launch you learn by touching:** drag across a real resort's week and the sky follows each day. Big text
  and VoiceOver get the plain version with the full explanation.
- **Accessibility:** the snow chart plays as an audio graph in VoiceOver, a "Snow days" rotor jumps between snowy
  days, and every screen was checked at the largest text sizes (grids and stacked buttons where rows would cut off).
- **Polish:** loading shapes instead of spinners, "Today" is always the first day (the feed starts on the resort's
  today), a slow rumble and thud when you open a resort with 18″+ coming (real iPhone only).
- **Snow map** (map button on Powder): every resort with snow coming as a glowing marker sized by its total, on 3D
  terrain, with a satellite switch. The feed now sends lat and lng; `map=1` allows up to 200 resorts.
- **Widgets and Watch match:** the app's skies, the glowing number, the week in bars, accent tinting for tinted and
  clear Home Screens, a bigger number in StandBy. Watch rows show the week in bars; a resort shows its sky.
- **iPad:** the app runs on iPad (device family 1,2 for the app and its extensions). Two-column resort forecast,
  centered reading widths, web pages start below the floating tab bar, the web view keeps the app's user agent.
  App Store needs iPad screenshots before 2.0 ships.
- **Fixes from review:** a link opened at launch (notification, crew invite) no longer gets lost to the offline
  page when a newer load replaces an older one; the map keeps its place when you come back and shares the pass
  with the Powder list.
- **App icon:** 3 directions drawn for Justin to pick (not in the app yet).
- Debug switches: `SNOWWAY_TAP_HERO=2` (and `SNOWWAY_POP=3`), `SNOWWAY_MAP=1`, `SNOWWAY_MAP_PICK=<slug>`,
  `SNOWWAY_DELAY=3`, `SNOWWAY_SCRUB` also works on the welcome.

## Still to do

1. Justin picks an app icon direction; finish it in Icon Composer layers (dark, tinted, clear).
2. Justin reviews 2.0 in the Simulator and marks up changes.
3. Test on a real iPhone: notifications end to end, the storm rumble, the Lock Screen countdown, dragging the chart,
   a notification tap with the app closed.
4. Ship the server side (it's backward compatible with 1.x), then the 2.0 build, TestFlight, App Store review.
   New store screenshots for iPhone and iPad from the live build.

## How to run the preview

1. In this worktree: `bin/rails server -p 3200` (copy `storage/development.sqlite3` from main first).
2. `cd mobile && npx cap sync ios`, then set `server.url` in `ios/App/App/capacitor.config.json` (not in git) to
   `http://localhost:3200/`.
3. Build the App scheme for an iOS 26 simulator, then launch with `SIMCTL_CHILD_SNOWWAY_BASE=http://localhost:3200`.
   Debug-only switches for screenshots: `SNOWWAY_OPEN=/resorts/alta` (or `/crew`), `SNOWWAY_SKIP_WELCOME=1`,
   `SNOWWAY_WELCOME_STEP=1`, `SNOWWAY_DEMO_CREWS=<token>,<token>`.

## Native Plan and Alerts (2026-12-05, branch `native-plan`)

Every tab's first screen is now native. Screenshots: `20-plan*.png` and `21-alerts*.png`.

- **Plan tab:** your crew trips first, then the planner: when (this weekend, next weekend, MLK, Presidents' Day, or
  your own dates up to 14 days), where (anywhere, a state or a resort), and who's going (a crew or just you with a
  pass). It ranks by the forecast for those dates, or the measured odds of a powder day further out, the same
  ranking as snowway.app/plan (TripPlanner). Rows zoom into the native forecast. "Start this trip" opens
  snowway.app/plan with that resort as your pick, where the trip page is made for the crew. "Places to stay and
  flights" opens the resort's dated stay page in the in-app browser, so the booking and flight links stay
  affiliate links. Below: the 4 trip-planning starters and every guide topic, each opening in the app's web view.
- **Alerts tab:** a soft ask with an example notification, or the way to Settings if notifications are off; recent
  alerts (tap opens what they're about, and the tab's red badge clears); biggest storms anywhere, the Thursday
  Powder Report and gear sales switches; each resort you follow with Turn off, and Add a resort by search; crew
  alerts for each crew on this phone; your pass; and "Home airport and more settings" (the web settings page).
  Every change uses the website's endpoints and is copied into the website's storage, so its buttons agree.
- **Web view:** waits in a hidden host loaded with the home page, so push registration and notification taps work
  from launch. Other pages open on the Plan tab over the planner. /notifications opens the native Alerts tab.
- **Server:** `/api/app/plan`, `/api/app/trips?tokens=`, `/api/app/guides`, and the app inbox
  (`/app_notifications`) accepts the `X-SnowWay-Native` header like `/push_subscriptions`. Tests:
  `test/integration/native_plan_api_test.rb`.
- Debug switches: `SNOWWAY_OPEN=/plan` or `/notifications`, `SNOWWAY_SCROLL=guides`, `SNOWWAY_SHEET=place|dates|add`,
  `SNOWWAY_DEMO_ALERTS=full|empty|denied`.
- Not verified in the Simulator: real push (turning an alert on needs a device token and APNs), the badge from a
  real notification, and a notification tap with the app closed.
