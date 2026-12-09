# Android 2.0 (native), branch android-2

Goal: match iPhone 2.0 on Android so it's built and tested before Play approves 1.0.2. Ship only after 1.0.2 is
live (a new upload during review restarts it). Work lives in the android-2 branch (worktree ../snow-way-android);
main keeps 1.0.2 for any fix Google asks for.

## How it's built
- Kotlin + Jetpack Compose (Google's native UI, the Android twin of SwiftUI). One `NativeActivity` with 5 tabs.
- Same `/api/app/*` JSON as iOS (`ui/Api.kt`, models in `ui/Models.kt`, field names match NativeData.swift).
- Pages without a native screen open in a WebView with the app user agent, like iOS does.
- The old Capacitor `MainActivity` stays in the build until every screen is native, then goes.

## Stages
1. [x] Base: Gradle (Kotlin 2.1, Compose BOM), theme, API client with saved copies, analytics, tab shell,
   routing for links. Powder tab and resort forecast. (12/8)
2. [x] Resort screen to iOS level: sky color by forecast, verdict and snow start time, chart you can touch,
   Mid/Summit, hour by hour (3 days), day by day (10 days), snow report tiles and links, storm stay card, places to
   stay, Plan a trip here, flights, gear sheet, pull to refresh, offline copy. Left for later: the alerts button
   (stage 5), home airport picker, 14-day hourly for Plus (stage 8). Note: the Stay22 map on /stay fails on the
   emulator in both 1.0.2 and 2.0 (connection reset; loads fine from the Mac). Check it on a real phone.
3. [x] Welcome (5 steps, same as iOS 2.1), pass choice, location, notifications permission.
   Done 12/9: touch the live week of the snowiest resort (the sky follows your finger), pass picker with each pass's top
   resort live, location and notification screens that go straight to Android's prompt, then your best bet this week
   (near you when location is on) with a button to its resort screen. Swipe works like stories. Skip on the first two.
   Test it again with `am start -n app.snowway/.ui.NativeActivity --ez SNOWWAY_WELCOME true` (debug builds only).
   Left: the "near you" best bet is unchecked on the emulator (its GPS stays on Mountain View); check on a real phone.
   The notification prompt is asked here, but alerts only arrive once FCM is wired up (stage 5).
4. [x] Near me (FusedLocation), map.
   Done 12/9, same as iPhone: never empty (guesses your city from the time zone before you share location), within
   300 miles by most snow, the closest mountains at any distance when nothing is near, a soft ask card, and a picker
   for a ski town or any resort (pinned first). iPhone's Near me has no map, so neither does this; a map waits for a
   reason (it needs a Google Maps key).
5. [x] Push natively: FCM token to /push_subscriptions, Alerts screen (inbox + settings), tap opens the screen.
   Done 12/9: the welcome's yes turns on "biggest storms anywhere", "Get <resort> powder alerts" on every resort
   screen, an Alerts screen (bell on Powder) with recent alerts, the anywhere / Thursday report / gear sales switches,
   resort alerts with Turn off and Add a resort, and the pass. Pushes show while the app is open too (PushService)
   and a tap opens the right screen. Same Firebase token as 1.0.2, so people who update keep their alerts.
   Also moved snowway.app links and the home screen shortcuts from the old web screen to the native app.
   Tested on the emulator end to end with real pushes, then turned every test alert off (server shows none).
   Left: crew alerts (stage 7), the Plus inches and 5 AM overnight controls and the 3-resort free limit (stage 8).
6. [x] Track: foreground service with GPS, runs and lifts, day detail on a map, share picture.
   The engine is a line-for-line port of TrackingKit (track/Tracking.kt); the iPhone's 8 segmenter tests pass on it
   (SegmenterTest). Raw log per day, resumes after the app is killed. Maps draw on a canvas from the saved points and the
   resort's OSM trails (no Maps key, works offline). Debug: `--ez SNOWWAY_REPLAY true --ei SNOWWAY_LAPS 4` with `--es url /ski`.
   Left for later: Health Connect, crew day sharing (stage 7), the 3-day free limit (stage 8), a stale first fix still
   stretches the map (distance already ignores it; port that guard to iOS too).
7. [x] Crew list and crew detail, trips, ride tags, Plan tab.
   Native Crew tab (list, new crew sheet, crew page with trip, season board, invite, pass ranking, settings: rename,
   home, email, leave), Plan tab (When/Where/Who, ranked picks, Start this trip, your trips), Trip page (RSVP,
   who's in, stays, calendar, cancel), ride tags (tag a friend from Contacts or by name, Messages with the link,
   the friend's /r/ screen), and crew day sharing (on save, on open, and retried for days that ended offline).
   Crew membership stays in the shared cookie jar, so 1.0.2 users keep their crews. All native requests send
   "SnowWayApp/1.0 (Android)" so the server keeps treating them as Android (Play billing rules).
   Debug: `--es SNOWWAY_BASE http://localhost:3000` plus `adb reverse tcp:3000 tcp:3000` runs against a local server.
   Tested end to end on the emulator against the local server. Left: /plan doesn't take a name, so a crew made from
   Plan shows "A friend" until you set one (same on iOS; send the saved first name there for both apps).
8. [x] Plus with Google Play Billing (Justin creates the products in Play Console), restore.
   ui/Plus.kt: Play Billing 9.1 (the plain library: billing-ktx 9.1 needs Kotlin 2.3). Same product ids as the App
   Store: app.snowway.plus.annual (subscription, a 7-day free trial offer), app.snowway.plus.lifetime and
   app.snowway.plus.trippass (one-time). The Trip Pass stays owned for its 7 days (so a reinstall keeps it), then is
   consumed so it can be bought again. Plus sheet (compare table, trial timeline, yearly, Trip Pass, lifetime,
   restore, terms), welcome, trial reminder 2 days before the end (AlarmManager), Plus card on Alerts with Manage in
   Google Play. Gates: a 4th resort alert, your own inches and the 5 AM call per resort, hour by hour past 3 days,
   ski days past your last 7. Same analytics events as iOS. Debug: `--ez SNOWWAY_PLUS true` turns Plus on.
   Tested on the emulator: free and Plus states, inches and 5 AM saved to the server. Real purchases need the products
   in Play Console and a build on a test track with a license tester (stage 9).
9. [x] Widgets (Glance: Powder Now and My Season, with picker previews), a Track shortcut in place of My mountains,
   Play screenshots (docs/store-assets/app/play2 on main), versionCode 4 / 2.0.0. Then: release AAB to internal testing.

## Testing
Emulator `snowway36` (API 36). Build: see mobile/README.md (JAVA_HOME openjdk@21). Debug: `adb shell am start -n
app.snowway/.ui.NativeActivity -d https://snowway.app/resorts/mt-baker` opens a screen directly.
