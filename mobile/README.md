# Snow Way phone apps (iPhone and Android)

A native shell (Capacitor 7) around https://snowway.app, with native push powder alerts. The site does all the
work: inside the app, `pwa.js` and `push_controller.js` detect `window.Capacitor` and use Apple's notifications.

- Bundle ID `app.snowway`, team Fast City LLC (`K36P898K34`), iOS 16+ (widgets need iOS 17).
- Push: the app sends its APNs device token to `/push_subscriptions` (platform `ios`). The server sends with
  `app/services/apns.rb` once Railway has `APNS_KEY_P8` and `APNS_KEY_ID` (`APNS_ENV=development` for Xcode builds).

## Native features
- **Notifications** (`apns.rb`, `AppDelegate.swift`): subtitle, badge, a forecast picture (the `NotificationService`
  extension, bundle `app.snowway.notifications`), "See forecast" and "Places to stay" buttons, and
  time-sensitive delivery for storms of 18"+ (breaks through Focus). Gear deals are a separate opt-in, sent quietly
  (passive) with `bin/rails push:deal TITLE=... BODY=... URL=/...` (add `DRY_RUN=1` to count devices first).
- **Haptics** (`@capacitor/haptics`, `pwa.js`): light taps on buttons, a tick on toggles, success and error buzzes.
- **Siri and Shortcuts** (`SnowWayIntents.swift`): "Where's the powder in Snow Way", "How much snow is Alta getting
  in Snow Way", "Open Vail in Snow Way". No setup; they also appear in the Shortcuts app and the Action button.
- **Widgets** (`SnowWayWidget`, bundle `app.snowway.widget`): Powder Now and My Resort, on the Home Screen and
  Lock Screen. They read `/api/app/...` on snowway.app.
- **Spotlight and Siri Suggestions** (`SnowWayPlugin.viewedResort`): resorts you open show up in iPhone search.
- **App Store rating prompt** (`SnowWayPlugin.requestReview`): after a signup, turning on alerts, starting or
  joining a crew, or ~10 seconds after opening a powder alert (pwa.js), from the 3rd session on, at most once every 4 months. Apple decides whether it actually shows.

## Build and run
1. `cd mobile && npm install && npx cap sync ios`
2. Open `mobile/ios/App/App.xcodeproj` in Xcode, pick an iPhone simulator or your phone, press Run.
   (Projects on an iCloud-synced Desktop can fail code signing with "resource fork ... not allowed".
   If so, build with DerivedData outside Desktop, which is Xcode's default.)

## Ship to the App Store (Justin)
First time: in Xcode, select each target (App, SnowWayWidget, NotificationService) > Signing & Capabilities, and
make sure the team is Fast City LLC with "Automatically manage signing" on. Xcode registers the two extension IDs
and the Time Sensitive Notifications capability itself.
1. Install Xcode 26 (required for uploads since April 28, 2026). macOS 15.8 can run it.
2. Accept the Apple Developer Program License Agreement.
3. developer.apple.com > Certificates, IDs & Profiles > Keys: create a key with Apple Push Notifications service.
   Download the .p8 once. Put its text in Railway `APNS_KEY_P8` and its Key ID in `APNS_KEY_ID`.
4. App Store Connect > Apps > + : new iOS app, name "Snow Way: Ski Snow Forecasts", bundle ID `app.snowway`.
5. In Xcode: Product > Archive > Distribute App > App Store Connect. (Export switches push to production.)
6. Listing text, privacy answers and screenshots: `docs/app-store-listing.md`, `docs/store-assets/ios-6.9-*.png`.

## Android (Google Play)
Same Capacitor shell, package `app.snowway`, targets Android 16 (API 36, which Play requires for new apps since
Aug 31, 2026). The app adds `SnowWayApp/1.0 (Android)` to its user agent, so the site serves the app layout
(`native_app?`) minus iPhone-only parts (`android_app?`: no Siri text, widgets or Live Activities). The tip jar stays hidden
(Play billing rules). The service worker is skipped inside the apps (Android dropped the app's user agent on
service-worker page loads).

- Tools (once): `brew install openjdk@21 && brew install --cask android-commandlinetools`, then
  `sdkmanager --sdk_root=$HOME/Library/Android/sdk "platform-tools" "platforms;android-36" "build-tools;36.0.0"`.
- Build: `export JAVA_HOME=/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home ANDROID_HOME=$HOME/Library/Android/sdk`
  then `cd mobile && npm run build:android`. The Play upload file is
  `mobile/android/app/build/outputs/bundle/release/app-release.aab`. Raise `versionCode` in
  `android/app/build.gradle` for every upload.
- Upload key: `~/.snowway-android/snowway-upload.jks` and `keystore.properties` (password inside). Not in git.
  Keep a copy of both in 1Password. With Play App Signing, a lost upload key can be reset through Play support.
- App Links: after Play creates the app, copy Play Console > App signing > SHA-256 into Railway
  `ANDROID_CERT_SHA256` (add the upload key's SHA-256 too, comma separated). Then snowway.app links open the app.
- Push: Firebase project `snow-way-38c67`. `android/app/google-services.json` (from Firebase > Project settings >
  Your apps, not secret but kept out of git) turns on Firebase in the build. The app sends its FCM token to
  `/push_subscriptions` (platform `android`) and `app/services/fcm.rb` sends with the HTTP v1 API once Railway has
  `FCM_SERVICE_ACCOUNT_JSON` (the service account key file's text). Channels (made in `MainActivity`): Powder
  alerts (high), Thursday Powder Report, Gear sales (low). Big storms send at high priority; the forecast picture
  shows when expanded. No action buttons on Android (FCM notification payloads can't carry them); a tap opens
  the page. Without both pieces the app hides the notification offers (`native_push?`) and shows email alerts.
