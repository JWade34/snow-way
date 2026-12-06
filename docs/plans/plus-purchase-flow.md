# SnowWay Plus purchase flow (research 12/6, Justin's goal: simplest before, celebration and value after)

Vendor numbers (RevenueCat, Superwall, Adapty) are self-reported. Sources are in each line.

## What works, with evidence
- **Slopes** (our closest peer): a one-screen "Trial Quickstart" (one graphic, one button, straight to Apple's sheet)
  raised trial starts 25% with trial-to-paid flat. Context entry points mattered: run-by-run detail drove about 10% of
  trials, a popup when recording starts at a resort another 10%. blog.curtisherbert.com/slopes-diaries-42-building-ramps-not-walls
- **Blinkist honest timeline** (today / reminder 2 days before / charge day): trial starts +23%, complaints -55%.
  revenuecat.com/blog/growth/multi-step-paywall
- **Show a preview, not a list:** a rich preview of the premium screen beat a feature list (+50% conversion,
  Unchaind, Dec 2025). superwall.com/case-studies/unchaind
- **Annual pre-selected** on 67% of top paywalls; 2 plans is most common; lifetime next to annual +10-15% revenue.
  adapty.io/blog/paywall-optimization-tests
- **Trials of 17-32 days** convert at 42.5% median vs 25.5% under 4 days; 82% of trials start on install day.
- **After purchase** (RevenueCat, May 2026), weakest to strongest: drop into the app, confirm, celebrate, restate what
  you got, show outcomes, give one clear next step. Clear trial terms are what cut refunds (6% to about 1%).

## Apple rules we must keep
- The billed price is the most prominent price; any monthly equivalent is smaller and below it.
- Trial wording: "14 days free, then $14.99/year". "Free" is never bigger than the price. No trial toggles.
- Show plan name, length, full price, what you get, Restore, Terms and Privacy.
- Paid features cannot require Apple Health access (5.1.1(ii)). Plus works without Health.

## The SnowWay flow
1. **Context sheet** (half height, from the trigger). Headline per trigger ("Get the 5 AM call for every mountain",
   "Your season, run by run", "See your heart on every run"). The person's own data blurred, snow over it, three
   short lines, one "See Plus" button.
2. **Apple's subscribe sheet** (SubscriptionStoreView), dark: "SnowWay Plus", the 3-row timeline (Today: everything
   unlocks / Day 12: we remind you / Day 14: $14.99 a year starts, cancel anytime before), yearly pre-selected,
   monthly, the founding lifetime under it, Restore, Terms, Privacy.
3. **Celebration:** a short snow burst (about 1.2 s, cyan and white, Reduce Motion fades instead), one success haptic,
   "You're in. Welcome to Plus.", three restated wins, one line from Justin, the day-12 reminder opt-in, and one next
   step (set a powder alert, or connect Apple Health if that was the trigger). No upsell on this screen.
4. **Day 12 reminder** scheduled at purchase: "Your Plus trial ends in 2 days. Keep it for $14.99/year, or cancel in
   Settings."

## Never
No paywall at launch or in onboarding. No fake urgency, countdowns or made-up counts. No more than one paywall per
session after "Not now". Free features never move behind Plus.

## Measure
paywall_shown (from), trial_started, purchased, day-0 and day-1 cancels, refunds.
