# App store submit checklist (App Store and Google Play)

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

## Maximize reach (every submission, both stores)
Justin's rule (2026-12-01): use every marketing slot each store offers.
- [ ] App Store: header asset (5244x2950 or 3840x1646) and search results asset filled, all screenshot sizes filled
      (6.9", 6.3", Duo, iPad if supported, Watch), app preview video when one exists, promotional text current with
      the season, keywords use all 100 characters with no repeats of words already in the name or subtitle.
- [ ] App Store: In-App Events for big moments (opening day, first big storm, holiday weeks), Custom Product Pages
      for distinct audiences (Ikon, Epic, crews), Product Page Optimization tests when there is traffic.
- [ ] Google Play: feature graphic (1024x500), all phone and tablet screenshots, short description (80 chars) and full
      description with the target keywords, promo video if one exists, Play LiveOps/Promotional content for events.
- [ ] Both: What's New reads as a reason to update, and the store listing links back to snowway.app.

## Submitting with in-app purchases
- [ ] The version and every new product go in ONE draft: Add for Review on each, always pick the existing draft, never
      "Create New Submission". The draft must list the version plus each product (and the subscription group) with no
      yellow warning before Submit. 12/8: 2.0 went in alone first and had to be cancelled and resubmitted.
- [ ] Every product has a display name and description (12/8: lifetime had none).

## After submitting
- [ ] Submission page shows "Waiting for Review" with the right version, build and items.
- [ ] Update docs/JUSTIN_TODO.md.
