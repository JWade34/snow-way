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
2. [ ] Resort screen to iOS level: hour by hour, snow report, storm stay card, alerts button, Plan a trip here.
3. [ ] Welcome (5 steps, same as iOS 2.1), pass choice, location, notifications permission.
4. [ ] Near me (FusedLocation), map.
5. [ ] Push natively: FCM token to /push_subscriptions, Alerts screen (inbox + settings), tap opens the screen.
6. [ ] Track: foreground service with GPS, runs and lifts, day detail on a map, share picture, Health Connect.
7. [ ] Crew list and crew detail, trips, ride tags, Plan tab.
8. [ ] Plus with Google Play Billing (Justin creates the products in Play Console), restore.
9. [ ] Widgets (Glance), shortcuts, Play screenshots, versionCode 4 / 2.0.0, internal testing track.

## Testing
Emulator `snowway36` (API 36). Build: see mobile/README.md (JAVA_HOME openjdk@21). Debug: `adb shell am start -n
app.snowway/.ui.NativeActivity -d https://snowway.app/resorts/mt-baker` opens a screen directly.
