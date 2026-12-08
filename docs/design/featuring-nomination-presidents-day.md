# App Store featuring nomination: SnowWay 2.0 for Presidents' Day

Updated 2026-12-08 for the approved 2.0 build (Track tab, crew trips). Originally 2026-12-06. Every
feature below was checked in the 2.0 Swift code (native-ios at 2cf8122). Each line's source file is in the notes at
the end.

Submit in App Store Connect > Featuring Nominations by **Friday, Jan 15, 2027**. That is 3 weeks before the publish
window opens (Apple's minimum lead time). 2.0 was approved 12/8, so submit as soon as it shows on the store: earlier gets wider consideration (Apple: up to 3 months ahead). If it isn't, nominate the Presidents'
Day In-App Event as New Content instead, and save this one for spring break (due Feb 8).

---

## Form fields

**Nomination name:**
SnowWay 2.0: native iPhone app for Presidents' Day

**Nomination type:**
App Enhancements

**Description:**
SnowWay 2.0 rebuilds the app natively for iPhone, with five tabs: Powder, Near me, Track, Crew and Plan.

Track records a ski day with the phone in a pocket: runs, lifts, vertical and top speed, the route on the resort's trail
map, live on the Lock Screen and Dynamic Island, and saved to Apple Health as a workout. Start it from Control Center,
the Action button or Siri.

Powder ranks every ski resort by the snow coming in the next 7 days, filtered to your Epic, Ikon, Indy or Mountain
Collective pass, with a snow map. Each resort has hour-by-hour forecasts at mid-mountain and the summit, and one tap
turns on storm alerts.

Plan picks the best resort for your dates. Crew is one link for the group chat: friends join without the app, see the
snow for the trip dates, say they're in, and share a season leaderboard. Widgets, an Apple Watch app and iPad split view
round it out.

Presidents' Day weekend (Feb 13 to 15) is one of the busiest ski weekends of the year. It's when groups decide where to
drive or fly, and SnowWay answers that question, then tracks the day once they're there.

**Publish date:**
Custom range: Feb 5, 2027 to Feb 15, 2027

---

## Additional Information

**Related apps:** none (SnowWay is our only app).

**Platforms:** iOS (iPhone and iPad). The Apple Watch app and its complication come with it.

**Relevant Countries or Regions:** keep the auto-selected list (the app's availability). The editorial fit is strongest
in the United States and Canada.

**Localizations:** English (U.S.), as auto-selected.

**In-App Events:** attach "Presidents' Day Powder Watch" once it is approved. Apple recommends attaching it early.

**Supplemental Materials (up to 5 URLs):**
1. https://snowway.app/app
2. A shared folder with the 2.0 screenshots (`docs/store-assets/app/ios2/`, 6.9", 6.3" and iPad 13" sets)
3. A 20-second screen recording: the Powder tab, a resort's chart, turning on an alert, sharing a crew
4. (Optional) A TestFlight public link to 2.0

**Helpful Details:**
Built with Apple technologies:
- A native tab bar with SwiftUI screens, system search, and Liquid Glass cards on iOS 26
- Swift Charts for the snow forecast, with an audio graph description for VoiceOver
- MapKit for the snow map
- Home Screen and Lock Screen widgets, Apple Watch widgets and complications, and a Control Center button
- Siri and Shortcuts ("Where's the powder in SnowWay?"), and Spotlight for resorts you've opened
- A Live Activity that follows a storm, started by push
- Time-sensitive notifications only for storms of 18 inches or more, so big storms break through Focus
- Core Haptics: a resort with a big storm coming rumbles when you open it
- Alternate app icons

Accessibility: VoiceOver labels on list rows, forecast days and the chart. At large text sizes the welcome screens
switch to a simpler layout and scroll so the button stays reachable. Falling snow and motion effects turn off with
Reduce Motion.

No account needed. The first launch shows a real resort's week that you can drag across, asks for your pass, then asks
once about notifications.

Who makes it: Fast City LLC, a one-person studio. Justin McKelvey ran snowboard and bike shops and lived in Vail before
building SnowWay.

---

## Notes for Justin (not for the form)

- Changed from the draft: the form now follows Apple's fields (name, type, description, publish date, additional
  information). Added Powder's pass filter and map, Near me, Plan, the Alerts tab, the welcome flow, MapKit, Spotlight,
  Core Haptics and alternate icons. Removed "Salt Lake City" from your bio: the About page only says Vail. Put it back
  if it's true.
- "Dynamic Type and VoiceOver throughout" became the narrower claim above. VoiceOver labels and the large-text welcome
  are in the code. A full large-text pass on every screen wasn't checked. Run the app at the largest text size before
  you claim more.
- No resort count on purpose. The site and the alert picture use different numbers (the alert screenshot says "#1 of
  179 resorts this week", and the running list says 365).
- Apple doesn't publish a length limit for Description. Keep it under about 1,000 characters to be safe. The
  description above is about 1,000.
- Sources in the code (native-ios): tabs `AppShell.swift:33-38`; pass filter `NativeStyle.swift:67`, search
  `PowderView.swift:52`, map `SnowMapView.swift:1,26`; chart `NativeStyle.swift:263-306` and `ResortDetailView.swift:320`,
  mid/summit `ResortDetailView.swift:323`, hourly `ResortDetailView.swift:640-650`, one-tap alerts
  `ResortDetailView.swift:424-427`; Near me guess and place picker `NearMeView.swift:1-6,330-384`; Plan
  `PlanView.swift:487-506,883`; crew `CrewDetailView.swift:264,386,408` and `app/controllers/crews_controller.rb:198`;
  Liquid Glass `NativeStyle.swift:117-120`; audio graph `NativeStyle.swift:404-423`; widgets
  `SnowWayWidget.swift:237,248,254`, watch `SnowWayWatchWidget.swift:72`; Siri `SnowWayIntents.swift:119`; Spotlight
  `SnowWayPlugin.swift:96-109`; Live Activity `StormActivityManager.swift:22-26`, `SnowWayWidget/StormLiveActivity.swift`;
  time-sensitive `app/jobs/powder_alert_job.rb:36,47`; haptics `NativeStyle.swift` (StormRumble); icons
  `AlertsView.swift:461,482`; welcome `WelcomeView.swift:97-137,183-240`; Reduce Motion `WelcomeView.swift:37`.
