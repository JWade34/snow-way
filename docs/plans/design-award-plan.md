# Look like a design award app: the plan (Justin, 2026-12-06)

Justin: "I don't think I'll win an award from Apple, but I'd like to at least look like I could." Do every item, one at
a time. Each one is finished only when its "Done means" checks all pass on a real phone and on iPad.

## How Plus and the money fit (decided first, because it shapes every screen)

- The app earns through SnowWay Plus and contextual affiliate links, not through upsell cards. Email capture stays
  aggressive on the website (unknown visitors) and calm in the app (app users are already reachable by push).
- In the app, email appears in two places only: the Alerts tab ("get it by email too") and right after someone turns
  on their first alert. Check PostHog first for how many app signups the Powder list card brings in.
- The tip jar and the Founding Member link go away when Plus ships. The founding lifetime plan replaces both.
- Affiliate links stay where they are useful: the storm rooms card, Places to stay, flights, gear. Never in a list.
- Plus lives in one place (a profile button on Powder) plus a small "Plus" badge where a limit is hit. No pop-ups.
- The signature storm moment stays free: it is the thing people share.

## The list, in working order

1. **Polish pass and clutter (5, 7).** Every screen at iPhone mini to Pro Max, iPad, largest text, Reduce Motion,
   offline, empty and loading states. Remove the Powder list email card (if PostHog agrees). Powder pass row into a
   title-line pill, "+" on Crew.
   Done means: a screenshot audit of every screen in each state with no truncation, no duplicate actions, no odd data.
2. **No web pages inside the app (2).** Guides and articles render natively from snowway.app's content (a reader
   screen). Crew screens fully native. Lodging and flights stay on snowway.app pages in the in-app browser (Stay22
   only pays on our pages), shown as a booking handoff, not as part of the app.
   Done means: no screen built from a web view except the booking handoff; email capture still measured.
3. **Apple's look and platform (3).** System Liquid Glass instead of hand-made glass; icon in dark, tinted and clear
   (Icon Composer); a real iPad layout (list and resort side by side); Lock Screen and StandBy widgets, Control
   Center control, storm Live Activity, Watch complications, Siri and Shortcuts actions.
   Done means: each one works on device and appears in the App Store listing.
4. **Accessibility and languages (4).** Audio Graphs on every snow chart, VoiceOver labels audited, largest text
   sizes, Reduce Motion, contrast. Spanish, French and Japanese.
   Done means: a VoiceOver walk of every tab, and each language checked by a native speaker before shipping.
5. **The first minute (6).** Setup asks where you ski (a town, a resort or your pass), not only where you are, so a
   skier in Texas sees snow on screen one.
   Done means: a fresh install from Austin shows real snow within 30 seconds.
6. **The signature moment (1).** A 3D mountain for each resort: drag through the week and watch snow pile up day by
   day, with haptics on the big days, also as the share card and the Live Activity.
   Done means: it runs at 120 fps on a recent iPhone and smoothly on older ones, works with VoiceOver, and people
   share it.
7. **Getting noticed (8), ongoing.** A featuring nomination in App Store Connect for 2.0 and for each big moment;
   In-App Events (opening days, first big storms, holiday weekends); a review ask after a happy moment (an alert
   that says it's dumping); a one-page press kit with Justin's story.
   Done means: a nomination is filed for each release and event.

Timing: Apple's design award finalists are usually updated by spring and announced in June, so aim to have 1 to 6
done by March 2027.
