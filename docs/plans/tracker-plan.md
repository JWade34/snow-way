# SnowWay ski and snowboard day tracker: build plan for 2.1

Draft for Justin, 2026-12-06. This plan replaces the "next season" timing in `docs/plans/snowway-plus-plan.md`. Tracking ships in 2.1 with Plus.

Facts marked **(verified)** were checked against Apple or Strava documentation on 12/6. Facts marked **(unverified)** must be confirmed on a device or in the docs before the step that depends on them.

---

## 0. What we are building, in one paragraph

You tap Start on the iPhone, the Watch, Control Center, the Action button or Siri. SnowWay records the day and splits it into runs, lifts and lift lines. It shows live vertical, run count and top speed on a live screen, a Live Activity, the Dynamic Island and the Watch. At the end it saves one workout with its route to Apple Health, matches the day with the snow that fell, and shows a day summary you can share. If you choose to, your crew sees where you are on a live map for that day only. Free users get today's runs, vertical, top speed, the Health save, the live crew map, and "your ski days this season matched with the snow." Plus adds full history and run-by-run replays, heart rate and effort per run, recovery, season vs season, Strava auto-upload and snow insights.

Rules that shape every step:
- Health data stays on the phone. It never goes to our server, PostHog, email, ads, or iCloud (guideline 5.1.3).
- Every permission prompt comes after a screen with one "Continue" button and no "Not now" (5.1.1(iv)).
- Nothing that is free today goes behind Plus. Data is always recorded and kept. Plus only unlocks viewing depth, so someone who upgrades in March sees their whole season.
- Location never needs "Always". When-in-use plus a background activity session is enough.

## 1. What exists today (from the repo)

- Targets in `mobile/ios/App/App.xcodeproj`: `App` (iOS, `app.snowway`, deployment target iOS 16.0), `SnowWayWidget` (iOS 17.0, holds `StormLiveActivity.swift`), `NotificationService`, `SnowWayWatch` (watchOS 10.0, `app.snowway.watchkitapp`, companion of `app.snowway`), `SnowWayWatchWidget`. MARKETING_VERSION is 2.0 everywhere.
- Native tabs in `mobile/ios/App/App/Native/AppShell.swift` (a `UITabBarController`): Powder, Near me, Crew, Plan, Alerts. There are already 5, so a sixth would push one into "More."
- The Watch app (`SnowWayWatch/SnowWayWatchApp.swift`) is a forecast list. It has no HealthKit, location or workout code. Its App Group is `group.app.snowway.watch`. The phone uses `group.app.snowway`, so the two never share a container. All Watch and phone data has to move through mirroring or WatchConnectivity.
- No StoreKit, HealthKit, CoreMotion or SwiftData code yet. CoreLocation is used in `NearMeView.swift` at kilometer accuracy.
- `App/Info.plist` has `NSLocationWhenInUseUsageDescription` = "...It isn't saved." **That string becomes false once crew sharing exists. It must be rewritten.**
- Live Activity pattern: `Shared/StormAttributes.swift` plus `App/StormActivityManager.swift` plus `SnowWayWidget/StormLiveActivity.swift`. Copy it for the ski day.
- Debug launch environment variables (`SNOWWAY_OPEN`, `SNOWWAY_DEMO_STORM`, `SNOWWAY_BASE`) are the house style for test hooks. The replay harness below follows them.
- Analytics: `Native/NativeGrowth.swift` `Analytics.capture` sends to PostHog. Tracker events must never carry Health data, metrics or location.
- Pre-prompt pattern with one "Continue" button: `WelcomeView.swift` line ~229 and `NearMeView.swift` line ~257.
- Rails: crews have no accounts. Each member is a signed cookie `crew_<token>` that holds `member_token` (`crews_controller.rb`, `cookie_key`). The native app reuses the web view's cookies (`SameHostCookies` in `NativeData.swift`). `config/initializers/filter_parameter_logging.rb` already filters `lat` and `lng`.
- Snow history: `SnowForecastable.refresh_forecasts_for!` only deletes rows from 2 days ago onward. Older `snow_forecasts` rows (`forecast_date`, `snowfall_inches` at mid-mountain, `snowfall_summit_inches`) stay, with values from the model's last pass (past_days: 2). So "snow that day" per resort already exists for this season. It is modeled snow (Open-Meteo), not resort-reported, and the wording must say so. `resorts.snow_depth_in` and `snow_depth_on` hold station depth for the last 3 days only.
- `/api/app/resorts` returns lat and lng but caps at 50 and has no elevations, so the tracker needs its own resort list endpoint.

## 2. Decisions for Justin (defaults chosen; change any before step 1)

**Decided 12/6 (Justin):** Ski replaces the Alerts tab (Alerts becomes a bell on the Powder title line). Snow that day =
48 hours. Minimum iOS 17: PostHog shows no iPhone visitors on iOS 16 in 90 days (3 on iOS 15, about 1% on iOS 17).
Decisions 4 to 6 use the defaults below.

1. **Minimum iOS goes from 16 to 17** for the `App` target. The tracker needs SwiftData, `CLBackgroundActivitySession`, `CLLocationUpdate.liveUpdates`, `CLMonitor` and Watch mirroring, which are all iOS 17. Check the iOS 16 share in PostHog (`$os_version` on `app_screen`) first. If it is above about 3%, keep 16 and hide the Ski tab below 17.
2. **Tab bar: replace the Alerts tab with a "Ski" tab in the middle.** The new order is Powder, Near me, Ski, Crew, Plan. Alerts moves to a bell button in the Powder and Near me title lines (the `TabTitle` trailing slot), with the same unread badge, and `/notifications` still routes there. Reason: alerts are set up once and checked rarely, while the tracker is used all day on the mountain. Alternative if you'd rather keep Alerts: Track lives only as a big "Start ski day" pill on Powder plus the bottom accessory, Control Center, the Watch and Siri. That has less presence, and the tracker is the feature this release is about.
3. **What "snow that day" means:** the snow in the 48 hours that ended at the end of the day you skied (the day before plus the day itself, mid-mountain). Labeled "about 14 inches fell (forecast model)." Option: only the overnight-before day.
4. **Crew Plus and the tracker.** Personal history, replays and body data need your own Plus. A crew with one Plus member gets crew tracker extras: the crew's day recap with everyone's vertical and the crew season board. This follows "one pays, the crew benefits" and keeps personal data personal.
5. **GPX export of a day is free.** It is your data, and it helps review and trust.
6. **Strava heart rate is off by default.** It is a separate switch with its own one-line consent.

## 3. Apple APIs and current behavior

### 3.1 Recording on Apple Watch
- `HKWorkoutSession` + `HKLiveWorkoutBuilder` + `HKLiveWorkoutDataSource`, as Apple's watch workout apps do. On watchOS the builder is available from watchOS 5 **(verified)**. Watch Info.plist needs `WKBackgroundModes` = `workout-processing` **(verified, Apple's background modes docs)**.
- For `.downhillSkiing` and `.snowboarding` the system makes a **segment event for each run**, delivered to `workoutSession(_:didGenerate:)` with metadata `HKMetadataKeyAverageSpeed`, `HKMetadataKeyMaximumSpeed`, `HKMetadataKeyAlpineSlopeGrade` and `HKMetadataKeyElevationDescended`. It also writes a `distanceDownhillSnowSports` sample at the end of each run. `motionPaused` comes at the end of each run and `motionResumed` at the start of the next **(verified, "Receiving Downhill Skiing and Snowboarding Data")**.
- Important: Apple's article says these sessions "do not continue to run in the background while paused." **The Watch app can be suspended on lifts.** Our own Watch GPS must pause on `motionPaused` and resume on `motionResumed`. Nothing on the Watch can be relied on to run during lift rides, which is one reason the phone owns the crew map.
- Only one workout session can run on the Watch. If someone starts Apple's Workout app too, we get `errorAnotherWorkoutSessionStarted` and our session ends **(verified)**. Handle this with a clear message and keep the phone recording going.
- Apple's own Workout app ski metrics in watchOS 26 are not documented. **(unverified: record one day with Apple's Workout "Downhill Snow Sports" and list what it saves before step 13.)**

### 3.2 Recording on iPhone with no Watch
- **iOS 26 supports workout sessions on iPhone.** `HKWorkoutSession(healthStore:configuration:)` and `HKLiveWorkoutBuilder` are iOS 26.0+ **(verified)**. All activity types are allowed. iPhone has no heart rate sensor, but it can pair any Bluetooth heart rate (GATT) wearable, such as Powerbeats Pro 2 **(verified, WWDC25 session 322)**. Whether AirPods Pro 3 heart rate reaches a third-party workout is **(unverified)**.
- The phone will lock. The first time a session starts, the system asks to allow workout data while locked. Plan for Lock Screen and Live Activity metrics that only show duration if data is unavailable **(verified, WWDC25 322 and the `HKWorkoutSession` overview)**.
- Crash recovery on iOS 26: `HKHealthStore.recoverActiveWorkoutSession(completion:)` when the launch says to handle active workout recovery. You must recreate the data source **(verified in the session transcript)**. A forum post said the property was missing in early Xcode 26 betas, and our `AppDelegate` has no scenes, so **(unverified: confirm the exact launch option name for a UIKit app without scenes)**.
- Siri can start, pause, resume and end a workout from the Lock Screen through `INStartWorkoutIntent` and its siblings, handled in the app **(verified, WWDC25 322)**.
- **Known iOS 26.4+ bug:** `HKWorkoutBuilder.finishWorkout` sometimes returns a nil workout and a nil error, more often when the phone is locked. There is no Apple fix yet (FB22396180, forum thread 825838) **(verified, forum)**. Our save must treat nil/nil as failure, query Health to confirm, keep the local day, and retry when the phone is next unlocked.
- **Known iOS 26 calorie issue:** live builder calories came out far too low for some activity types (FB18766460) **(verified, forum, beta-era)**. Test `.downhillSkiing` on iPhone. If it is low, show calories only when a heart rate source is present and label them as an estimate.
- Whether an iPhone workout session alone keeps the app running in the background is **(unverified)**. We do not depend on it. Location in the background runs the recorder either way (3.4).
- iOS 17 to 25 iPhones get the same recorder without a live session. Core Location, CMAltimeter and CMMotionActivity record the day, and at the end it is saved with `HKWorkoutBuilder` (iOS 12+), adding the route, distance samples and segment events ourselves.

### 3.3 Mirroring the Watch to the iPhone
- The Watch calls `startMirroringToCompanionDevice()`. The iPhone sets `HKHealthStore.workoutSessionMirroringStartHandler` in `didFinishLaunching`, and the system launches the phone app in the background to receive it. Data moves both ways with `sendToRemoteWorkoutSession(data:)` (WWDC23 "Build a multi-device workout app", watchOS 10 / iOS 17). The method names are **(verified)** in the `HKWorkoutSession` docs. Version details come from the WWDC23 session.
- Starting from the phone: `HKHealthStore.startWatchApp(with:)` launches the Watch app with a configuration. Apple's advice is to start on the Watch when one exists, to get all metrics, then mirror **(verified, WWDC25 322)**.
- WatchConnectivity (`WCSession.transferFile`) moves the Watch's raw log to the phone after the day ends, as a backup to mirroring.

### 3.4 Location, altitude and motion
- iPhone: `CLLocationUpdate.liveUpdates(.fitness)` (iOS 17) with `UIBackgroundModes: location`, plus a `CLBackgroundActivitySession` while recording. That session keeps a when-in-use app receiving location in the background and shows the system indicator (iOS 17+, watchOS 10+) **(verified)**. Never ask for Always.
- Altitude: `CMAltimeter.startRelativeAltitudeUpdates` (barometer, precise for change, drifts with the weather) plus `startAbsoluteAltitudeUpdates` (iOS 15+) as an anchor. Needs `NSMotionUsageDescription`. Every Apple Watch SE has a barometric altimeter.
- `CMMotionActivityManager` gives automotive, walking, stationary and unknown. It trims the drive in and out and spots skinning.
- Resort detection: `CLMonitor` with a circular condition around starred and nearby resorts (iOS 17). It sends a local notification, "At Alta? Start your ski day," which opens the start flow. It never auto-records.

### 3.5 HealthKit types
- Workout types: `.downhillSkiing`, `.snowboarding`, `.crossCountrySkiing` and `.snowSports` (the docs say snowSports is for "sledding, snowmobiling, or building a snowman"). None are deprecated **(verified)**. Mapping: Ski → downhillSkiing. Snowboard → snowboarding. Cross-country → crossCountrySkiing. Backcountry or skinning → downhillSkiing plus our metadata key `app.snowway.touring = true`, because there is no touring type. We never use snowSports for our own saves. We do read it when importing.
- Write: `HKObjectType.workoutType()`, `HKSeriesType.workoutRoute()` (route through `HKWorkoutRouteBuilder`, or the live builder's series builder on iOS 26), `distanceDownhillSnowSports` (iOS 11.2+ / watchOS 4.2+, cumulative, made automatically on the Watch **(verified)**), `activeEnergyBurned`, and `heartRate` (the Watch builder saves it).
- Workout metadata we write: `HKMetadataKeyElevationDescended` (day total), `HKMetadataKeyMaximumSpeed`, `HKMetadataKeyAverageSpeed`, `HKMetadataKeyIndoorWorkout = false`, `HKMetadataKeyTimeZone`, plus custom string keys `app.snowway.resort` (slug), `app.snowway.runs` (count) and `app.snowway.version`. Each run is an `HKWorkoutEvent` of type `.segment`, carrying the same per-run keys Apple uses, so Fitness and other apps read it the Apple way.
- Read: workouts and routes (also catches days recorded by Apple's Workout app or Slopes that saved to Health), `heartRate`, `restingHeartRate`, `heartRateVariabilitySDNN`, `sleepAnalysis`, `vo2Max` (optional), `bodyMass` (for calorie estimates on iPhone-only days). Effort: `workoutEffortScore` and `estimatedWorkoutEffortScore` (iOS 18 / watchOS 11) **(unverified names and availability; confirm before step 15)**. Whoop writes HRV, resting heart rate and sleep to Apple Health. What Garmin Connect writes is **(unverified)**. Check both apps before promising "works with Whoop and Garmin" in copy.

### 3.6 System surfaces
- Live Activity (ActivityKit) started and updated locally while recording. **Activities end after 8 hours.** Restart the activity at 7.5 hours if the day is still running. On iOS 18 / watchOS 11 the Live Activity also shows in the Watch Smart Stack, which covers people without our Watch app recording.
- iOS 26 `UITabBarController.bottomAccessory` (`UITabAccessory`) **(verified, iOS 26.0+)** shows the running day above the tab bar on every tab, like a music mini player. On iOS 17 to 25, use a slim bar at the bottom of each tab.
- Control Center and Lock Screen control: a `ControlWidgetToggle` "Ski day" (iOS 18) backed by an App Intent.
- iPhone Action button: any App Shortcut ("Start ski day") can be picked in Settings.
- Watch Ultra Action button: App Intents `StartWorkoutIntent` (watchOS 9+). The person picks Settings > Action Button > Workout > SnowWay **(verified)**.
- Watch Double Tap: `.handGestureShortcut(.primaryAction)` on the Pause button (watchOS 11).
- Watch Control Center controls on watchOS 26 are **(unverified)**. If they exist, reuse the same control.

## 4. Run and lift detection

### 4.1 How the leader behaves
Slopes detects runs and lifts automatically, and reviewers mostly praise it. It still sometimes needs editing (short beginner lifts get merged, and lift-line time gets folded in). It added a timeline editor with a movement heat bar for fixing run and lift boundaries (App Store listing and reviews). Whether it uses the barometer or OpenStreetMap lift lines is **(unverified)**. Our bar: get it right without editing on 95% of days, and make editing quick for the rest.

### 4.2 Inputs, about once a second
GPS fix (lat, lng, horizontal accuracy, Doppler speed, speed accuracy, course), barometric relative altitude (smoothed), absolute altitude anchor, motion activity, and on the Watch, the system segment events. Every sample is written to the raw log first (section 6), and the classifier reads from that same stream. Live and replay therefore run the same code.

### 4.3 Filters
- **Altitude:** relative barometer altitude through a 5-second median filter, then a 1 m hysteresis (ignore wiggles under 1 m). Barometer drift from weather (a storm can move pressure by several hPa, tens of meters over a day) is fixed by re-anchoring at each lift top and bottom: to the OSM station elevation when known, else to the average GPS altitude over the lift ride. Vertical per run is the barometer difference inside the run, a short window where drift is negligible.
- **Speed:** Doppler `speed` only when `speedAccuracy` < 1.5 m/s and `horizontalAccuracy` < 20 m. Top speed is the maximum of a 3-sample rolling median (kills single spikes), capped at 40 m/s (89 mph), and cross-checked against the position change over 3 seconds (within 25%).
- **Vertical speed:** slope of filtered altitude over a 20-second window.

### 4.4 States and rules (online, for the live screen)
States: `run`, `lift`, `liftLine`, `stopped`, `traverse`, `climb` (skinning or hiking), `transport` (car or bus), `liftDown` (riding a gondola down).

- **Run starts** when vertical speed is below -0.3 m/s for 20 seconds and horizontal speed is above 2 m/s. It **ends** at the last descending sample before 90 seconds of no descent, or when a lift starts.
- **A run counts** if it descended at least 30 m (100 ft) and lasted at least 30 seconds. Shorter pieces merge into the run next to them. Stops under 3 minutes inside a run (waiting for a friend, a fall) do not split it.
- **Lift:** vertical speed above +0.5 m/s for 60 seconds, steady speed (coefficient of variation under 0.25), and a straight track (every point within 15 m of the line from start to now). Surface lifts (T-bar, platter, carpet) climb slower. Accept +0.2 m/s when the track is within 30 m of an OSM drag lift or magic carpet line.
- **Lift line:** a `stopped` or shuffling period (under 1 m/s, under 5 m vertical) right before a lift. It is counted on its own and shown as "time in line."
- **Gondola down-load:** descending, but straight and with very steady speed, along an OSM aerialway or (with no map) straight within 10 m for over 200 m at a near-constant speed. This becomes `liftDown`. It is not a run and it adds no vertical.
- **Flat cat tracks:** under 20 m of vertical change for 2 minutes at 2 to 8 m/s. Between two descending pieces of the same run, it stays part of the run. Otherwise it is `traverse`. Skating shows up as walking motion at low speed.
- **Skinning uphill:** climbing at 0.05 to 0.35 m/s vertical, under 1.5 m/s horizontal, with frequent heading changes (switchbacks) and walking motion. This is `climb`, not a lift. In Backcountry mode the day shows "climbs" and "vertical climbed," and runs are counted the same way.
- **Transport:** automotive motion, or over 15 m/s on a road far from any piste. Trimmed from the start and end of the day.
- **On the Watch,** system segment events are a strong vote. A run boundary inside 20 seconds of an Apple segment boundary snaps to it.

### 4.5 Offline pass when the day ends (what gets saved)
After Stop, run a two-pass smoother over the whole day: a small hidden Markov model (states as above, transition costs tuned on fixtures) solved with Viterbi. It can look forward as well as back, so it fixes cases the live pass got wrong, like a short lift merged into a run. The live screen can show a run count that changes by one when the day is finalized. That is fine, and the summary is the truth.

Then name each lift and run from OSM (section 7.4). A run gets a name when at least 60% of its points are within 25 m of one named piste. Otherwise it gets the name of the lift it started from: "Run off Collins."

### 4.6 Editing (free for today, Plus for past days)
On the day summary timeline, a long press on a segment offers "Mark as lift", "Mark as run", "Split here", and "Merge with next." Edits rerun the stats and update the Health workout's metadata. If a run count changes, delete and re-save the workout, keeping the same UUID mapping locally.

## 5. Metrics and how each is computed

| Metric | Source | Notes |
|---|---|---|
| Vertical descended | Barometer, summed over `run` segments only | Not lifts, not liftDown. Day total also written to `HKMetadataKeyElevationDescended`. |
| Runs | Count of `run` segments after the offline pass | Each saved as an HK segment event |
| Top speed | Filtered Doppler (4.3) | Per run and per day. Shown in mph or km/h by `Locale.measurementSystem`, with an override in settings. |
| Distance | Horizontal and vertical combined over runs ("ski distance") and total day distance | Ski distance is saved as `distanceDownhillSnowSports` samples, one per run (the phone path writes them; the Watch makes its own) |
| Time on snow | Sum of run durations, plus lift time, line time and day length | |
| Heart rate per run | HealthKit `heartRate` samples in each run's interval, read on demand | Average, max, and time in 5 zones from max HR (age-based or the Health value) |
| Effort per run | Edwards TRIMP from zones, scaled 1 to 10. Apple's effort score as the day value when available. | Plus |
| Calories | Live builder `activeEnergyBurned` (Watch or BLE HR) | iPhone only with no HR: hide, or show "about" from MET 5.3 times body mass, labeled an estimate |
| Recovery | HRV (SDNN) and resting HR the next morning against your 30-day average, plus sleep that night | Plus. Read only. |

Heart rate, effort and recovery numbers are **never stored in SwiftData**. They are read from HealthKit when a screen needs them and kept in memory. The health data has one home, which makes 5.1.3 easy to keep.

## 6. Storage, sync and offline

- **Raw log while recording:** an append-only binary file per day in `Application Support/Tracking/<dayID>/raw.swlog` (fixed-size records: time, lat, lng, accuracies, speed, course, baro altitude, motion code, battery level). Flush every 10 seconds and `fsync` every 30. **File protection `.completeUntilFirstUserAuthentication`**, because the default `.complete` would make writes fail while the phone is locked. Same protection on the SwiftData store file. A 7-hour day at 1 Hz is about 25k records, roughly 1 MB.
- **SwiftData (iOS 17)** in the App Group container `group.app.snowway`, so widgets and the Live Activity can read today's summary. Models:
  - `SkiDay`: id, start, end, resort slug, sport, mode (resort or backcountry), totals, `healthWorkoutUUID`, `stravaActivityID`, `snowInches48h` (cached), `edited`, `source` (phone, watch, imported).
  - `Segment`: day, kind, start, end, vertical, distance, topSpeed, avgSpeed, name, liftName, difficulty, and a compressed polyline (`Data`, delta-encoded, about 5 m resolution) for maps and replays.
  - `ImportedWorkout`: Health workouts from other apps (UUID, resort match) so the season list includes them.
  - The raw log is kept for 30 days for reprocessing when the algorithm improves (Plus replays use the polylines, not the raw log), then deleted. Settings has "Keep raw recordings" for debugging builds only.
- **No CloudKit.** Guideline 5.1.3(ii) forbids storing personal health information in iCloud. Routes are not strictly health data, but staying out of iCloud keeps the rule simple. Restores are covered two ways: the device's own iCloud or computer backup includes Application Support and the App Group, and "Rebuild from Apple Health" rebuilds days from HK workouts and routes on a new phone.
- **Watch:** keeps its raw log until the phone confirms receipt over `WCSession.transferFile`, then deletes it. The Watch shows only the current day and the last day.
- **Offline on the mountain:** recording, the live screen, the Live Activity and the Health save need no network. On day start (and on Wi-Fi the night before for starred and nearby resorts), the app downloads the resort's lift and run map and today's snow number. The crew map queues the last position only (never a backlog) and sends it when signal returns. Strava uploads queue and retry.
- **What goes to the server:** only the live crew position while sharing is on (section 8), and requests for public data (resort map, snow for a resort and date). Snow requests carry a resort slug and dates but no member token, install id, or metrics.

## 7. Rails work

### 7.1 Resort points for on-device matching
`GET /api/app/resort_points`: every resort with slug, name, lat, lng, base and summit elevation (ft) and timezone. ETag-cached, refetched weekly. The phone picks the resort by nearest point within 5 km (and inside summit plus 300 m), all on device.

### 7.2 Snow for a day
`GET /api/app/snow_days?resort=alta&dates=2026-12-01,2026-12-14` (up to 120 dates): for each date, `snow_in` (that day), `snow_48h_in`, summit equivalents, `temp_high_f`, `weather_code`, and `source: "model"`. Reads `snow_forecasts`. The response is identical for everyone, so it can be cached publicly.
- Backfill: a rake task `resorts:backfill_snow_history` fills missing past dates from Open-Meteo's historical archive API, for imported Health days from before SnowWay kept rows. Run it once for 2025-26 and check how far back `snow_forecasts` rows already go in production (step 0).
- Add a test so the refresh job can never delete rows older than 2 days (the history now depends on it).

### 7.3 Strava token exchange (the secret never ships in the app)
`POST /api/app/strava/token` (code → tokens) and `POST /api/app/strava/refresh` (refresh token → new tokens). The server calls Strava with `client_secret` from Rails credentials and returns the tokens. **It stores nothing and logs nothing.** Add `:code, :refresh_token, :access_token` to `filter_parameters`. Rate limit by IP.

### 7.4 Resort lift and run map (OpenStreetMap)
- New table `resort_maps`: resort_id, `lifts` (json: name, aerialway kind, line coordinates, top and bottom elevation), `runs` (json: name, `piste:difficulty`, line coordinates), fetched_at.
- Rake task `resorts:import_osm_maps`: one Overpass query per resort bbox for `aerialway=*` (chair_lift, gondola, cable_car, mixed_lift, drag_lift, t-bar, j-bar, platter, rope_tow, magic_carpet) and `piste:type=downhill`. It simplifies lines to 5 m and refreshes monthly from `config/recurring.yml`.
- `GET /api/app/resorts/:slug/map`, ETag-cached.
- ODbL: show "© OpenStreetMap contributors" on every map screen that uses it.

### 7.5 Live crew map
- Migration `create_crew_positions`: `crew_member_id` (unique, one row per member, upserted), lat and lng (decimal, 5 places), `accuracy_m`, `state` (run, lift, line, stopped), `resort_id`, `recorded_at`, `expires_at`. Index on `crew_member_id` and `expires_at`.
- `POST /api/app/crew_positions` with JSON `{crews: [token…], lat, lng, accuracy_m, state, resort}`. For each token the server checks the signed `crew_<token>` cookie (same rule as `crews#rsvp`). It upserts only for crews where you are a member. `expires_at` = now + 20 minutes.
- `DELETE /api/app/crew_positions` with `{crews: [...]}` stops sharing and deletes rows now.
- `GET /api/app/crews/:token/positions` is members only (cookie check). It returns members whose rows are not expired: name, state, seconds since update, lat, lng, accuracy. The current public `crews` endpoint stays public and never gets positions.
- `PruneCrewPositionsJob` every 10 minutes deletes expired rows and anything from before local midnight at the row's resort. **No position history is kept anywhere.** lat and lng are already filtered from logs.
- Tests: non-members get 404; expired rows are never returned; DELETE removes rows; a member of crew A cannot post into crew B.

## 8. Live crew map: who sees whom

- **Opt-in per crew, per day.** On Start, if you are in crews, the start sheet has a row for each crew: "Share my location with Powder Hounds today." It starts off. A remembered choice ("Always share with this crew on ski days") can be turned on from the crew's page, never by default.
- **Who sees you:** only members of the crews you picked, only while your day is recording, only your latest point. Stopping the day or turning the switch off deletes your row on the server right away.
- **What you see:** the crew map shows friends sharing today, at any resort, on a MapKit map with the resort's lifts and runs. Each friend is a pin with initials and state ("On Collins lift", "On a run", "In line, 4 min", "Last seen 6 min ago"). Tap a friend for their distance and "Directions" (walking, in Apple Maps). You see friends even if you aren't sharing, so people can try it. A line at the top says "You're not sharing" with a button.
- **Indicators:** while you share, the live screen, the Live Activity and the bottom accessory show "Sharing with Powder Hounds." iOS also shows its own location indicator from the background session.
- **Cadence:** post on each state change (run end, lift start) and every 60 seconds while moving. Nothing is sent while `stopped` for more than 5 minutes, except a heartbeat every 5 minutes. A viewer polls every 15 seconds while the crew map is on screen and never in the background. GPS is already on for recording, so sharing only adds tiny requests (under 1 KB). Plan for under 1% extra battery a day and measure it in step 18.
- **Watch:** a "Crew" page lists friends sharing, with state and distance, fed by the phone over WatchConnectivity.
- **Families:** the same rules. No child accounts, nothing kept after the day.

## 9. Screens and UX

Look: the existing Brand palette (ink, card, snow cyan, amber), SF Rounded heavy numbers (`Font.snowNumber`), the snow gradient used on the Watch, system Liquid Glass on iOS 26. Every screen gets VoiceOver labels, Audio Graphs on the speed and altitude charts, the largest Dynamic Type sizes, Reduce Motion, light mountain glare (high contrast option), and big glove-friendly targets (at least 60 pt on the live screen).

### 9.1 The Ski tab (`TrackView`)
- **No day running:** a big "Start ski day" button with the sport picker (Ski, Snowboard, Cross-country, Backcountry) and the detected resort ("Alta · 9 inches new today"). Below it is "Your season": ski days this season as cards, each with the resort, date, vertical, runs and the snow ("Dec 14 · Alta · 14 inches fell"). The list includes days imported from Health. The card count is free. Free users can open today and the most recent day. Older days open a blurred preview of the real run-by-run detail with one line, "Every run, every day with Plus," and tapping opens the Plus sheet.
- **Day running:** the tab opens the live screen.

### 9.2 Start flow
1. Tap Start (or a control, Siri or the Watch).
2. First time only, and only for what isn't decided yet, one pre-prompt screen each, every one with a single "Continue":
   - Location: "SnowWay follows your runs while your day is on. You'll see a blue pill at the top of the screen. Your runs stay on your phone." → system prompt (when in use).
   - Motion: "Your phone's barometer measures your vertical. It is far more exact than GPS." → triggered by the first altimeter start.
   - Apple Health: "Save each ski day to Apple Health and see your heart rate on each run. Health data stays on your iPhone." → `requestAuthorization` for the write and read set. A denial does not block recording.
3. Start sheet: sport, resort (auto, with "Change"), crew sharing rows, "Record on Apple Watch" when a Watch with the app is paired (default on).
4. A 3-second countdown (it also gives sensors time to warm up, as Apple suggests), then the live screen.

### 9.3 Live screen (`TrackLiveView`)
- Top: resort name and a state chip that animates between states ("On a run", "On Collins", "In line 3:10", "Stopped").
- Center: vertical today, huge, counting up during runs with a soft haptic on each 1,000 ft.
- Grid: runs, top speed, time on snow, current speed (during runs only).
- A mini map of the current run, a crew strip (avatars of friends sharing, tap for the crew map), and a heart rate line when a Watch is recording (free live; per-run history is Plus).
- Controls: Pause, and End as **hold to end** (1 second, with a ring) so a pocket tap can't end the day. Plus a lock button that blocks touches (for skiing with the phone out).
- Battery chip when under 30%, with "Battery saver" (section 10).
- After each run a toast slides in for 3 seconds: "Run 7 · 1,240 ft · 48 mph · Chips."

### 9.4 Day summary (`DayDetailView`)
- A hero map of the whole day: runs colored by speed, lifts dashed, OSM lifts and runs faint underneath. On iOS 17+ use MapKit `.imagery(elevation: .realistic)` for 3D terrain.
- Stat grid: vertical, runs, top speed, ski distance, time on snow, time on lifts, time in line, calories when known.
- A snow card: "About 14 inches fell at Alta in the 48 hours before. A powder day." Uses the 7.2 data, with the snow pile art from `SnowPile.swift`.
- Timeline: runs and lifts as a bar across the day, tappable, editable (4.6).
- Run list: name, difficulty dot, vertical, top speed, duration. Heart rate and effort per run are Plus.
- "Saved to Apple Health" with a check, or "Retry" when the save failed (3.2 bug).
- Buttons: Share, Export GPX, Upload to Strava (Plus, or automatic).

### 9.5 History and season (Plus)
A calendar of the season. Season totals, best day, most vertical, top speed, and resorts skied. **Season vs season** (lines of cumulative vertical, this season over last). Plus also unlocks past days' full detail and editing.

### 9.6 Run replays (Plus, `RunReplayView`)
A 3D MapKit camera follows a dot down the run (`MapCamera` with heading from the course, pitch 60°). A scrubber, playback at 1x to 8x, and synced speed and altitude charts. Heart rate overlays when available. "Replay the day" chains every run with lifts skipped. Reduce Motion turns the camera flight into a flat map with a moving dot.

### 9.7 Share card (`ShareCardView`)
Rendered with `ImageRenderer` in story (9:16) and square sizes. The route silhouette in the snow gradient, the big vertical, runs and top speed, resort and date, the snow line ("14 inches new") and a small SnowWay mark. Shared through `ShareLink`. Heart rate never appears on a share card unless the person turns it on for that card.

### 9.8 Bottom accessory and the tab
On iOS 26 the running day shows in `bottomAccessory` on every tab: state chip, vertical, runs. Tap it to open the live screen. On iOS 17 to 25 a slim bar shows above the tab bar.

### 9.9 Live Activity and Dynamic Island (`SkiDayLiveActivity`)
- Lock Screen: resort, state, vertical, runs, top speed, elapsed time (`Text(timerInterval:)` so it ticks without updates), and "Sharing with Powder Hounds."
- Dynamic Island compact: a skier glyph plus vertical. Trailing: runs. Expanded: state, last run, top speed, and a Pause button through a `LiveActivityIntent`.
- Updates on state changes and at most every 30 seconds otherwise. Restart at 7.5 hours (the 8-hour cap).
- Smart Stack on the Watch comes free on iOS 18 / watchOS 11.

### 9.10 Watch app
The forecast stays the root. A "Ski" button sits at the top of the list, and the app opens straight into the live day when one is running.
- Start: sport picker and detected resort. Start from the phone arrives through `startWatchApp(with:)`.
- Live pages (vertical paging, the watchOS 10 style): (1) vertical, runs, state, speed; (2) heart rate, zone, this run's effort; (3) crew list; (4) controls: Pause (Double Tap), End (hold), "Lock" (water lock style touch lock). `TimelineView` drops to a once-a-minute cadence when `isLuminanceReduced`.
- A haptic plus a toast at the end of each run.
- Summary on End, then "Saved to Health."
- Complication (SnowWayWatchWidget): "Start ski day" when idle, today's vertical when running.
- Ultra Action button: `StartWorkoutIntent`.

### 9.11 Siri, Shortcuts, Action button, Control Center
App Intents in `Shared/TrackIntents.swift`: `StartSkiDayIntent` (sport parameter), `PauseSkiDayIntent`, `EndSkiDayIntent`, `SkiDayStatsIntent` ("How much vertical today?"). They go in `AppShortcutsProvider` next to the existing ones in `App/SnowWayIntents.swift`. Lock Screen workout control on iOS 26 also uses `INStartWorkoutIntent` handling as Apple shows. Control Center: a `ControlWidgetToggle` in `SnowWayWidget`.

## 10. Battery

- **Goals, measured on device:** iPhone (13 or newer) uses no more than 30% over a 6-hour day in Best mode and no more than 18% in Battery saver. Watch SE ends a 6-hour day above 10% with the phone along. (Plus plan figure: about 7 hours of SE workout tracking. **Unverified.** Measure Watch SE 2 and SE 3.)
- **GPS modes:**
  - Runs: best accuracy, no distance filter, about 1 Hz.
  - Lifts and lines: keep updates but use a 20 m distance filter. Altitude comes from the barometer, which costs almost nothing.
  - Stopped more than 10 minutes (the lodge): drop to 100 m accuracy, and wake on altimeter change over 5 m, motion activity change, or `CLLocationUpdate.stationary` turning false.
  - Never stop updates entirely while the day runs. A cold GPS start costs more than it saves and misses the start of a run.
- **Battery saver** (offered at 30%, automatic at 15% with a toast): 10 m accuracy and a 5 m distance filter on runs, Live Activity updates only on state change, and crew posts every 2 minutes. Vertical stays exact because it comes from the barometer.
- **Watch:** when the phone is recording, the Watch runs no location manager of its own. The route comes from the phone, and the system still uses GPS for its own ski segments. Watch-only days (cellular Watch, phone left behind) turn on Watch GPS, paused during `motionPaused`. Point people to watchOS Low Power Mode during workouts for SE days.
- **Cold:** lithium cells lose capacity below 0°C. A first-day tip says to keep the phone in an inner pocket. The battery level goes in the raw log so we can see cold-weather drain per device.
- **Screen:** the live screen dims after 30 seconds, and the Live Activity carries the glance.
- Measure with the raw log battery column plus MetricKit `MXMetricPayload` location and CPU in TestFlight.

## 11. Health permissions and free vs Plus

- Asked in context: at the first Start, or from Profile ("Connect Apple Health"), per the 12/6 decision. Never during Welcome. A pre-prompt with "Continue" goes before Apple's sheet.
- Write set: workouts, workout routes, downhill snow sports distance, active energy, heart rate (Watch).
- Read set: workouts, routes, heart rate, resting heart rate, HRV, sleep, body mass, effort scores.
- HealthKit doesn't say whether read access was granted. A day with no heart rate shows "No heart rate for this day" with a "Check Health access" link to Settings, never an error.
- **Free:** saving each day to Health, live heart rate on the Watch, and "your ski days this season matched with the snow" (counts, resorts, vertical when available, snow).
- **Plus:** heart rate and effort per run and per day, recovery the morning after (HRV and resting HR against your baseline, sleep), season vs season, and insights joined with the snow:
  - "Deepest day: 14 inches at Alta"
  - "You ride 6 mph faster on groomer days" (groomer = under 1 inch in 48 hours)
  - "Your vertical vs this season's snowfall"
  - "Powder days skied: 5 of 9 near you"
  - "Most time in line: Saturdays"
- Locked cards show a blurred preview built from the person's real data with one line and open the Plus sheet.
- The "Apple Health" name and the Works with Apple Health badge follow Apple's marketing guidelines.

## 12. Strava

- **Terms (checked 12/6):** apps "may include the option to upload activities" (API agreement 7.1). Strava data can only be shown to the user it belongs to. Apps "may not create applications that compete with or replicate Strava functionality." That is a judgment risk for a tracker, and our case is upload-only, like many ski apps. The current agreement is reported effective June 1, 2026. The full 2026 text and any new intermediary rule are **(partly unverified)**, so read the agreement in full before step 17.
- **Capacity:** new apps start at 1 athlete ("Single Player Mode"), can self-upgrade to 10, and **need Strava's review to go past 10** **(verified)**. Apply in step 0, because review takes time and nothing ships until it passes.
- **Rate limits are per app, across all users:** 200 requests per 15 minutes and 2,000 a day overall. The non-upload bucket is 100 per 15 minutes and 1,000 a day **(verified)**. One upload is about 3 requests (upload, then 1 or 2 status polls at no faster than 1 per second). So about 650 uploads a day before an increase. Read `X-RateLimit-Usage`. On 429, back off to the next 15-minute window with jitter. Ask Strava for a higher limit in the review.
- **Flow:** "Connect Strava" uses `ASWebAuthenticationSession` with scope `activity:write` and the official "Connect with Strava" button. The code goes to our Rails exchange (7.3), and tokens go to the Keychain (`kSecAttrAccessibleAfterFirstUnlock`).
- **Upload:** `POST /api/v3/uploads` with a GPX 1.1 file (gzipped), `data_type=gpx.gz`, `sport_type` = `AlpineSki`, `Snowboard`, `NordicSki` or `BackcountrySki`, and `external_id` = our day UUID (prevents duplicates). Poll `GET /uploads/:id` for `activity_id` **(verified)**. Heart rate goes in GPX extensions only when the person turned it on.
- **Plus:** auto-upload at day end, Wi-Fi or cellular, from a queue that survives relaunch. Free users get nothing here, which matches the decision.

## 13. App Review and privacy

- **Info.plist (App), rewritten strings:**
  - `NSLocationWhenInUseUsageDescription`: "SnowWay uses your location to find snowy resorts near you and, when you start a ski day, to record your runs. Your runs stay on your iPhone unless you share your spot with your crew."
  - `NSMotionUsageDescription`: "SnowWay reads your iPhone's barometer to measure your vertical on each run."
  - `NSHealthShareUsageDescription`: "SnowWay reads your ski workouts, heart rate, heart rate variability and sleep to show your heart rate on each run and how you recovered. This data stays on your iPhone."
  - `NSHealthUpdateUsageDescription`: "SnowWay saves each ski day to Apple Health as a workout with its route."
  - Add `UIBackgroundModes: location`. Whether `workout-processing` is needed on iOS 26 is **(unverified)**. Add it only if the iOS 26 sample or docs require it.
- **Watch Info:** the same Health and location strings, plus `WKBackgroundModes: workout-processing`.
- **Entitlements:** `com.apple.developer.healthkit` on App and SnowWayWatch (no clinical records, no background delivery). The capability must also be turned on in the developer portal for both bundle ids.
- **2.5.4 (background modes):** location runs only while a day is recording, with the system indicator, and stops at End. Review note: "Start a ski day on the Ski tab; background location records runs while the phone is locked. Test with the attached GPX in the simulator or the demo day (Settings > Demo)." Ship a hidden "Demo day" replay that reviewers can run (it uses the replay harness).
- **5.1.1(iv):** every pre-prompt has one "Continue" and no "Not now". Check each pre-prompt screen against the past rejection before submitting.
- **5.1.3:** no Health data in PostHog, email, ads or iCloud. A unit test checks that `Analytics.capture` property keys never include heart, hrv, sleep, effort, calories, vertical, speed, lat, lng or resort for tracker events. Allowed tracker events: `track_started {source: phone|watch|control|siri}`, `track_saved {recorder: phone|watch}`, `track_share_tapped`, `crew_map_opened`, `strava_connected`, `paywall_shown {from: history|replay|hr|insights}`.
- **Privacy policy** (`app/views/pages/privacy.html.erb`): add tracking, Health, crew location sharing (what, who, how long: deleted at day end), Strava, and OSM attribution.
- **App Store privacy label:** add **Precise Location** (App Functionality, linked to you through your crew name, not used for tracking). Add **Health and Fitness** (App Functionality) because of the Strava upload and the heart rate toggle, a conservative reading since the data otherwise never leaves the phone. Update `PrivacyInfo.xcprivacy` in App with `NSPrivacyCollectedDataTypePreciseLocation`. The Watch manifest needs no collected types (it sends nothing to us).
- **Review notes** list: the Health use, the background location reason, the crew sharing opt-in, and how to see the Plus paywall.

## 14. Code layout

New local Swift package for the logic that needs no UI, so it can be tested on a Mac with `swift test`:

`mobile/ios/TrackingKit/`
- `Package.swift` (iOS 17, watchOS 10, macOS 14)
- `Sources/TrackingKit/Sample.swift`, `RawLog.swift` (binary read and write), `AltitudeFilter.swift`, `SpeedFilter.swift`, `LiveClassifier.swift`, `DayReprocessor.swift` (HMM and Viterbi), `DayStats.swift`, `ResortMap.swift` (OSM lines, lift and run matching), `GPXWriter.swift`, `Zones.swift` (HR zones, TRIMP), `Insights.swift`
- `Tests/TrackingKitTests/` with `Fixtures/` (recorded and synthetic `.swlog` days plus expected results as JSON)

Add the package to the `App` and `SnowWayWatch` targets.

**iPhone (`mobile/ios/App/App/`):**
- `Tracking/TrackRecorder.swift`: the day's state machine and owner of sources (actor)
- `Tracking/LocationFeed.swift`, `AltimeterFeed.swift`, `MotionFeed.swift`, `ReplayFeed.swift` (DEBUG and demo)
- `Tracking/PhoneWorkout.swift`: the iOS 26 `HKWorkoutSession` path and the iOS 17 to 25 `HKWorkoutBuilder` save, with verify-after-save and retry
- `Tracking/WatchLink.swift`: the mirroring handler and WCSession
- `Tracking/SkiDayStore.swift`: SwiftData models and container (App Group, file protection)
- `Tracking/HealthAccess.swift`: authorization, reads, the Health import of past ski days
- `Tracking/SnowMatch.swift`, `ResortLocator.swift`, `ResortMapCache.swift`
- `Tracking/CrewShare.swift`: posting and polling
- `Tracking/StravaLink.swift`: OAuth, Keychain, upload queue
- `Tracking/SkiDayActivityManager.swift`: the Live Activity
- `Native/TrackView.swift`, `TrackLiveView.swift`, `TrackStartSheet.swift`, `TrackPermissionView.swift` (the shared "Continue" pre-prompt), `DayDetailView.swift`, `DayTimelineView.swift`, `SeasonView.swift`, `RunReplayView.swift`, `CrewMapView.swift`, `ShareCardView.swift`, `StravaSettingsView.swift`, `TrackAccessory.swift`
- Edit `Native/AppShell.swift` (tabs, bottom accessory, routes `/ski`, `/ski/day/<id>`, `/crew/<token>/map`), `AppDelegate.swift` (mirroring handler and workout recovery before the window), `SnowWayIntents.swift`, `Info.plist`, `App.entitlements`, `PrivacyInfo.xcprivacy`
- Bell button for Alerts in `PowderView.swift` and `NearMeView.swift` (if decision 2 stands)

**Shared (`mobile/ios/App/Shared/`):** `SkiDayAttributes.swift`, `TrackIntents.swift`, `WatchMessages.swift` (Codable phone and Watch messages), `SkiDaySnapshot.swift` (today's numbers for widgets in the App Group)

**Widget (`SnowWayWidget/`):** `SkiDayLiveActivity.swift`, `SkiDayControl.swift`, and a "Today on the mountain" Lock Screen widget

**Watch (`SnowWayWatch/`):** `WatchWorkoutManager.swift`, `WatchTrackView.swift` (start, live pages, summary), `WatchPhoneLink.swift`, `WatchCrewView.swift`, `WatchStartIntent.swift` (`StartWorkoutIntent`), plus `SnowWayWatch.entitlements` (HealthKit)

**Watch widget (`SnowWayWatchWidget/`):** the ski complication

**Rails:**
- `db/migrate/*_create_crew_positions.rb`, `*_create_resort_maps.rb`
- `app/models/crew_position.rb`, `resort_map.rb`
- `app/controllers/api/app_controller.rb` (resort_points, snow_days, resort map)
- `app/controllers/api/crew_positions_controller.rb`, `api/strava_controller.rb`
- `app/jobs/prune_crew_positions_job.rb`, `config/recurring.yml`, `config/routes.rb` (inside the `api/app` scope)
- `lib/tasks/resorts.rake` (`import_osm_maps`, `backfill_snow_history`)
- `config/initializers/filter_parameter_logging.rb`
- Tests under `test/controllers`, `test/models` and `test/jobs`

## 15. Testing

### 15.1 Off the mountain
- **TrackingKit unit tests** on synthetic days. A generator walks OSM lifts and runs of three real resorts (Alta, Stowe, Breckenridge) with GPS noise (5 to 15 m), barometer noise and drift (±3 hPa over the day), speed spikes, lift lines, a 45-minute lunch, a gondola down-load, a T-bar, a magic carpet, a long cat track, a fall, and a skinning climb. Each fixture has expected runs, vertical (±2%) and top speed (±3%).
- **Recorded days:** a DEBUG "Record raw" switch exports `.swlog` files through the share sheet. Every team day on snow becomes a fixture with a hand-written truth file (runs written down on the chair). Ask the first crews to send theirs in TestFlight.
- **Health history fixtures:** export past ski days from Apple's Workout app (routes, no barometer) to test the GPS-only fallback and the import.
- **Replay harness:** `SNOWWAY_REPLAY=<fixture>` (DEBUG) and `SNOWWAY_REPLAY_SPEED=10` feed a raw log through `ReplayFeed` into the real recorder. That drives the live screen, Live Activity, crew posts (to `SNOWWAY_BASE` local Rails) and the Health save on device or simulator. The same feed powers the hidden reviewer demo day.
- **Simulator GPX:** scheme GPX files in `mobile/ios/App/TestRoutes/` (`alta-day.gpx`, `gondola-down.gpx`) for Xcode's Simulate Location. The simulator has no barometer, so the GPS-altitude fallback is what it tests. Real classifier coverage comes from the replay harness.
- **Watch simulator:** workout sessions run there. Simulated workout data is **(unverified)**, so confirm what it produces. Mirroring is tested on real devices.
- **Rails:** controller and job tests for positions (membership, expiry, delete), snow_days and Strava exchange (with a stubbed Strava).
- **UI:** screenshot audits for each Track screen at mini, Pro Max and iPad, the largest text, VoiceOver, offline, empty (no days yet), first day, 60 days, and locked Plus states (the design-award plan's "Done means" checks).

### 15.2 On the mountain (start this week; real days are the bottleneck)
Devices: iPhone 13 mini (iOS 17), iPhone 15 Pro (iOS 26), Watch SE 2, Series 9 or later, Ultra 2.

Each test day, run SnowWay, Slopes and Apple's Workout app at once, and write down each run on the chair.

Acceptance:
- Run count matches the written log on every run over 100 ft
- Vertical within 3% of the sum of OSM lift vertical for laps
- Top speed within 5% of Slopes
- Battery inside section 10 goals
- No lost day

Cases to hit at least once:
- Gondola down-load, T-bar or platter, magic carpet, lift line over 10 minutes, lunch over 45 minutes
- A cat track over 1 km
- Phone in an outer pocket at -15°C
- Airplane mode all day
- App force-quit mid-day, phone reboot mid-day
- Watch dies mid-day, Watch-only day (cellular)
- Phone locked for 4 hours, then End from the Lock Screen
- Three people sharing on the crew map, one losing signal
- One skinning lap
- The iOS 26.4+ locked save (End from the Live Activity while locked)

## 16. Build order (each step is small enough to verify alone)

**Step 0. Groundwork this week.**
Turn on HealthKit for `app.snowway` and `app.snowway.watchkitapp` in the developer portal. Register the Strava app, self-upgrade to 10 athletes and submit for review. Check the iOS 16 share (decision 1). In production, check how far back `snow_forecasts` rows go for Alta. Turn on "Record raw" in a dev build and ski with it.
Done means: Health capability shows on both ids. Strava review is submitted. A one-line note in this file records the iOS 16 share and the earliest snow row date. At least one real `.swlog` day exists.

**Step 1. TrackingKit package and raw log.**
Done means: `swift test` passes on a Mac. A round trip of 30k samples is byte-identical. The package links into the App and Watch targets and both build.

**Step 2. Filters.**
Done means: synthetic tests pass. Top speed ignores injected 120 mph spikes. Vertical stays within 1% with ±3 hPa drift after lift re-anchoring.

**Step 3. Classifier and offline pass.**
Done means: every synthetic fixture (all cases in 4.4) matches its truth file. Step 0's real day matches the written run log.

**Step 4. Replay harness and demo day.**
Done means: `SNOWWAY_REPLAY=alta-synthetic` on the simulator produces the same summary as the unit test.

**Step 5. SwiftData store and the iPhone recorder (iOS 17 path).**
Includes `CLBackgroundActivitySession`, the altimeter, motion, raw log protection and recovery after relaunch.
Done means: a 2-hour locked-phone walk keeps a continuous log. Force-quit (by the system) and reboot mid-recording both continue the same day without a gap of over 2 minutes.

**Step 6. Pre-prompts and the Health save.**
Covers the `TrackPermissionView` pre-prompts, the iOS 26 `HKWorkoutSession` path, the 17 to 25 `HKWorkoutBuilder` path, route, distance, segments, metadata, verify-after-save and retry.
Done means: the day appears in Fitness and Health as Downhill Skiing with a map and segments on both iOS 17 and iOS 26. A forced nil/nil save retries and succeeds on next unlock. Each pre-prompt has one "Continue."

**Step 7. Ski tab and live screen.**
Covers the tab change, the Alerts bell, the live screen and the bottom accessory.
Done means: a replay at 10x drives the live screen and accessory. The `/notifications` route still reaches Alerts. Screenshot audit passes.

**Step 8. Live Activity, Dynamic Island, control, intents.**
Done means: on a locked iPhone a replayed day updates the Lock Screen. Pause works from the Island. The Control Center toggle starts and ends a day. "Hey Siri, start ski day in SnowWay" works locked. The 8-hour restart works in a time-compressed replay.

**Step 9. Day summary, timeline, editing, GPX export.**
Done means: split, merge and relabel update stats and the Health workout. The GPX opens in Apple Maps and Strava's file importer.

**Step 10. Watch recording.**
Covers the workout manager, live pages, segments, start from phone, mirroring, file transfer and the Ultra Action button.
Done means: three on-snow test days pass (Watch plus phone, Watch only, phone only). Exactly one Health workout per day. The phone's Live Activity updates from the Watch. Apple's Workout app running at the same time gives a clear message.

**Step 11. Resort maps.**
Covers the OSM import, the endpoint, the cache, lift and run names, and attribution.
Done means: Alta, Stowe and Breckenridge show named lifts and runs. Gondola down-load fixtures go from "heuristic" to "matched." The map works in airplane mode after one download.

**Step 12. Snow match and season list.**
Covers resort_points, snow_days, the backfill, the Health import of past ski days, and the free season list.
Done means: a phone with last season's Apple Workout ski days shows them with resorts and snow. Free users see the list. Older day detail shows the blurred Plus preview.

**Step 13. Crew map.**
Covers the Rails table, endpoints, prune job, tests, the iOS sharing rows, `CrewMapView`, indicators and the Watch crew page.
Done means: Rails tests pass. Three phones see each other within 20 seconds. Stopping removes your pin within 15 seconds for others. No rows remain after the prune. The battery delta for sharing is measured.

**Step 14. Plus gates.**
Depends on the StoreKit work in the Plus plan. Covers the `Plus.isActive` gate, crew Plus (decision 4), locked previews from real data, and the paywall `from` values.
Done means: buying in the sandbox reveals full history immediately with no data missing. Canceling hides it without deleting anything.

**Step 15. Body data.**
Covers heart rate and zones per run, effort, recovery (HRV, resting HR, sleep), season vs season and insights.
Done means: with a Watch day, per-run HR matches the Health app's chart for that window. The analytics test proves no health keys leave the phone. Recovery shows "not enough data" until 7 mornings exist.

**Step 16. Replays and share cards.**
Done means: a replay runs at 60 fps on an iPhone 13 mini and 120 fps on a Pro. Reduce Motion gives the flat version. The share card renders in both sizes in under 300 ms with no HR unless toggled.

**Step 17. Strava.**
Covers the Rails exchange, OAuth, the upload queue, 429 backoff, the heart rate toggle and auto-upload for Plus.
Done means: with Strava's review approved, a day uploads as AlpineSki with the right map. A second upload of the same day is rejected as a duplicate through `external_id`. Airplane mode queues and later sends.

**Step 18. Battery pass.**
Covers the modes, the saver, the Watch GPS rules and MetricKit.
Done means: the section 10 goals are met on the on-mountain matrix, written in this file with device, temperature and percentages.

**Step 19. Accessibility and languages.**
Done means: a VoiceOver walk of start, live, summary, replay and Watch. Audio Graphs on the charts. Spanish, French and Japanese strings checked by native speakers (per the design-award plan).

**Step 20. Privacy and review package.**
Covers Info.plist strings, entitlements, `PrivacyInfo.xcprivacy`, the privacy policy page, the App Store label, review notes and the reviewer demo day.
Done means: a fresh install walkthrough with a checklist of 5.1.1(iv), 2.5.4 and 5.1.3 passes. The label is updated in App Store Connect.

**Step 21. TestFlight with the first crews, then on-mountain sign-off.**
Done means: 15 or more real days across at least 5 resorts with no lost day, the acceptance numbers in 15.2 met, and crash-free sessions at 99.5% or better.

**Step 22. Submit 2.1.**
Covers the What's New text and the featuring nomination with an In-App Event ("Track your first powder day").
Done means: approved, with no review question we hadn't answered in the notes.

## 17. Risks to watch

- **Real snow days are the limiting resource.** Steps 0, 3 and 10 need them, so record raw days from now on.
- **Strava review timing and the "replicate Strava" clause.** If review isn't approved by submission, ship 2.1 with Strava hidden behind a remote flag and turn it on later without an app update.
- **iOS 26.4+ silent save failure.** The retry and the local copy cover it. Watch Apple's forum thread for a fix.
- **Watch suspension on lifts** (Apple's documented behavior). The phone owns everything that must run during lifts.
- **Snow numbers are model-based.** The wording always says "fell (forecast model)." Never call them resort-reported.
- **OSM coverage gaps at small hills.** The heuristics must stand alone, and the fixtures include a "no map" version of every case.

## Sources checked 12/6

- Apple: [HKWorkoutSession](https://developer.apple.com/documentation/healthkit/hkworkoutsession), [HKLiveWorkoutBuilder (iOS 26.0+)](https://developer.apple.com/documentation/healthkit/hkliveworkoutbuilder), [HKWorkoutActivityType](https://developer.apple.com/documentation/healthkit/hkworkoutactivitytype), [Receiving Downhill Skiing and Snowboarding Data](https://developer.apple.com/documentation/healthkit/receiving-downhill-skiing-and-snowboarding-data), [distanceDownhillSnowSports](https://developer.apple.com/documentation/healthkit/hkquantitytypeidentifier/distancedownhillsnowsports), [CLBackgroundActivitySession](https://developer.apple.com/documentation/corelocation/clbackgroundactivitysession-3mzv3), [StartWorkoutIntent](https://developer.apple.com/documentation/appintents/startworkoutintent), [UITabBarController.bottomAccessory](https://developer.apple.com/documentation/uikit/uitabbarcontroller/bottomaccessory), [WWDC25 session 322](https://developer.apple.com/videos/play/wwdc2025/322/), [Configuring background execution modes](https://developer.apple.com/documentation/xcode/configuring-background-execution-modes)
- Apple forums: [finishWorkout nil/nil on iOS 26.4+](https://developer.apple.com/forums/thread/825838), [iOS 26 calorie issue](https://developer.apple.com/forums/thread/792607)
- Strava: [Rate limits and athlete capacity](https://developers.strava.com/docs/rate-limits/), [Uploads](https://developers.strava.com/docs/uploads/), [API agreement](https://www.strava.com/legal/api)
- Slopes: [App Store listing and reviews](https://apps.apple.com/app/slopes/id643351983)

### Critical files for implementation
- /Users/justinmckelvey/projects/snow-way/.claude/worktrees/native-ios/mobile/ios/App/App/Native/AppShell.swift
- /Users/justinmckelvey/projects/snow-way/.claude/worktrees/native-ios/mobile/ios/App/App/AppDelegate.swift
- /Users/justinmckelvey/projects/snow-way/.claude/worktrees/native-ios/mobile/ios/App/SnowWayWatch/SnowWayWatchApp.swift
- /Users/justinmckelvey/projects/snow-way/.claude/worktrees/native-ios/mobile/ios/App/App.xcodeproj/project.pbxproj
- /Users/justinmckelvey/projects/snow-way/.claude/worktrees/native-ios/app/controllers/api/app_controller.rb
- /Users/justinmckelvey/projects/snow-way/.claude/worktrees/native-ios/mobile/ios/App/App/Info.plist
