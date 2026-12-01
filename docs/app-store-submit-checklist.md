# App Store submit checklist (iOS)

Claude runs every item before an archive and again before pressing Submit. Any miss blocks the submission.
Written 2026-12-01 after 1.0.1 was rejected (5.1.1(iv) and 2.3.7).

## Before Justin archives
- [ ] Xcode is the newest release. Apple warns with ITMS-90725 when the SDK is old, and from April 2027 it refuses
      builds made without the iOS 27 SDK (Xcode 27, which needs macOS Tahoe 26.6+). Check: `xcodebuild -version`.
- [ ] `MARKETING_VERSION` matches the App Store Connect version, and `CURRENT_PROJECT_VERSION` is higher than any
      uploaded build, in every target (app, widgets, watch, notification service).
- [ ] `npx cap sync ios` run, and the simulator build compiles.
- [ ] New entitlements or capabilities (Associated Domains, push, App Groups) are listed for Justin to approve in Xcode.

## The app itself (reviewers use an iPhone, an iPad and an Apple Watch)
- [ ] Every screen before a system permission request has one button that says "Continue" or "Next", no "Not now",
      no close button, and always goes straight to the system request (guideline 5.1.1(iv)).
- [ ] Features that need a permission ask in context, and still work after "Don't Allow".
- [ ] No price or "free" claims inside screens Apple may treat as metadata.
- [ ] Tip jar: US storefront only, opens Stripe in Safari, unlocks nothing (3.1.1(a)). Matches the review notes.
- [ ] Walk the app on a phone-size app-UA browser: welcome, each tab, a resort, crew create and leave, alerts.
      Nothing opens Safari except outside links meant to.

## Metadata and screenshots
- [ ] No price words in screenshots, app name, subtitle, keywords or promotional text: free, $, paywall, discount,
      sale, cheap, no cost (2.3.7). The description is the only place price info may go.
- [ ] Every screenshot set (6.9", 6.3", Duo, iPad, Watch) checked image by image, including Asset Library items in
      the submission.
- [ ] What's New only lists things live in this build or on the site.
- [ ] App Review notes match how the app behaves now (permission flow, tip jar, links).

## After submitting
- [ ] Submission page shows "Waiting for Review" with the right version, build and items.
- [ ] Update docs/JUSTIN_TODO.md.
