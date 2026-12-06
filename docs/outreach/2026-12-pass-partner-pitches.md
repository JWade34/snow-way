# Pass partner pitches (drafted 2026-12-06)

Running list row 15. Justin reviews and sends everything. Nothing here has been sent. No Gmail drafts, no forms filled.
Every pass page below was opened on 2026-12-06 unless noted.

## The model: the Slopes and Indy Pass deal (as written in the repo)

There is no SnowWay deal with Slopes. "The Slopes deal" in our docs is Slopes' own deal with Indy Pass, written up in
`docs/marketing/2026-12-growth-plan.md` (section 5):
- "Every Indy Pass comes with free access to Slopes Premium for 2 of your riding days"
  (https://getslopes.com/partners/indypass). It started in 2021-22 (SnowBrains).
- Why it works: the pass puts the app in front of every buyer, at no cost to the app maker.
- Indy is out this season. Its shop page lists "Free OpenSnow Premium through Jan. 31, 2027" (checked 12/4). Pitch
  Indy for 2027-28.

**What SnowWay can offer a pass right now** (growth plan, and checked in the code):
- A powder ranking for their pass only, free to their passholders. For Mountain Collective this already exists:
  https://snowway.app/mountain-collective-resorts (live, 200 on 12/6), and Mountain Collective is one of the four
  passes you can pick in the app, in crews and on the alerts page (`Resort::PICKABLE_PASSES`). For the other passes
  below it would be new work: a page like the Mountain Collective one, plus adding the pass to the picker.
- Crews: friends add their pass and see where they can all ski (`app/models/crew.rb`).
- Later, not now: after Pro launches (Oct 2027), "2 free months of Pro" for passholders. That is the direct copy of the
  Slopes perk. Don't offer it yet. The founding membership is hidden until its payment link is set, so it's not in
  these pitches either.

**What we ask for:** a link or mention to passholders (pass page, app, newsletter or social), so the ranking reaches
them. Nothing paid either way.

| Pass | On sale for 2026-27? | Contact route | Verified route? |
|---|---|---|---|
| Mountain Collective | Yes, "NOW ON SALE FOR THE 26/27 SEASON" | support@mountaincollective.com, 1-877-328-2257, site chat | Yes, but support only. No partnerships contact published |
| Power Pass (Mountain Capital Partners) | Yes, "2026/2027 Power Pass Is On Sale NOW!" | info@mcp.ski, 970-382-2890 | Yes (corporate general inbox) |
| Snow Pass (Snow Partners) | Yes, "Winter 26/27" lineup, "On sale through Dec. 31" | Form at https://mysnowpass.com/contact-us/, Instagram @thesnowpass | Yes (form only) |
| Powder Alliance | Yes, as a benefit of 2026/27 member passes (Loveland confirms) | john@mthigh.com, 760-316-7803, form at https://powderalliance.com/contact | Yes |

Left out: Indy Pass (OpenSnow this season, see above). Ski Utah passes (the Ski Utah snow report is "powered by"
OpenSnow, per https://www.skiutah.com/passes/gold-and-silver-passes). Freedom Pass (no official site or 2026-27 partner
list found, only third-party pages). Epic and Ikon (too big for now, per the growth plan).

---

## 1. Mountain Collective

**Verified.** https://mountaincollective.com/: "NOW ON SALE FOR THE 26/27 SEASON." Adult (19+) $759, Teen $624, Kids
$334. "27 dream destinations": 13 in the US, 8 in Canada, plus Japan, France, Australia, New Zealand and Chile.
Whiteface is marked "NEW THIS SEASON". The site doesn't say who owns the pass.

**Contact.** https://mountaincollective.com/support-contact/: support@mountaincollective.com, 1-877-328-2257 (English),
and chat. No press, media or partnerships email is published. A search for a media contact found nothing. Best path:
send to support and ask them to forward it to marketing. Justin could also look for their marketing lead on LinkedIn
by hand.

**What we already have for them.** https://snowway.app/mountain-collective-resorts, plus the Mountain Collective pick
in the app, crews and alerts. SnowWay tracks 20 of the 21 North American destinations. Bromont is missing.

**Notes.**
- `db/pass_guide.yml` still says $729 adult, $594 teen, $304 kids (checked 11/9). The site now shows $759, $624,
  $334. That's a fact fix for the pass pages, with the source above.
- `db/resort_facts.yml` has no Bromont, Megève or Mt Buller. Bromont is the only North American gap.
- Search results mention a new referral bonus day for 2026-27 (SAM, Steep and Cheap). Not checked on the official
  site, so it's not in the pitch.

**Subject:** A free powder ranking for Mountain Collective passholders

> Hi there,
>
> Could you pass this to whoever handles partnerships? Thanks so much.
>
> I build SnowWay, a free snow forecast site and iPhone app that ranks about 330 North American resorts by 7-day
> forecast snow, every 6 hours. Mountain Collective is already one of the passes people can pick, and we have a page
> that ranks your destinations by the snow coming this week: https://snowway.app/mountain-collective-resorts
>
> It's free for your passholders, with no account needed. I'd love to work with your team on getting it in front of
> them, in your app, emails or social, whatever fits. Happy to co-brand it or add anything that would help your
> holders plan their two days at each mountain.
>
> Would that be worth a short call?
>
> Thanks,
> Justin McKelvey
> https://snowway.app

(About 125 words.)

---

## 2. Power Pass (Mountain Capital Partners)

**Verified.** https://www.thepowerpass.ski/: "2026/2027 Power Pass Is On Sale NOW!" Twelve mountains listed: Arizona
Snowbowl, Brian Head, Nordic Valley, Pajarito, Purgatory, La Parva, Lee Canyon, Sandia Peak, Sipapu, Spider Mountain
Bike Park, Valle Nevado, Willamette Pass. Tiers include Power Pass, Power Pass Select, Power Pass Core, Weekday and
Power Kids. No prices on that page. The page lists "Mountain Capital Partners" under "Our Company" and links to mcp.ski,
but doesn't say in words who owns the pass. https://mcp.ski/ calls MCP the "3rd Largest U.S. Ski Resort Operator" (by
number of resorts), and says kids 12 and under ski free with the Power Kids Pass.

**Contact.** https://www.mcp.ski/contact: corporate office, info@mcp.ski, 970-382-2890, 2615 Main Ave, STE B, Durango,
CO 81301. No marketing or partnerships contact is listed.

**SnowWay coverage.** 7 of the 9 US ski areas: Arizona Snowbowl, Brian Head, Purgatory, Lee Canyon, Sandia Peak,
Sipapu, Willamette Pass. Pajarito and Nordic Valley are not on SnowWay yet (Pajarito has no coordinates in our list).
Those two should be added before we build a Power Pass page.

**Note.** Price is unclear. Third-party results say Pajarito listed $749 early-bird and Purgatory shows $1,149, with
unclear tiers. Don't quote a price.

**Subject:** A powder ranking for Power Pass skiers

> Hi there,
>
> Could you pass this to whoever runs Power Pass marketing? Thanks so much.
>
> I build SnowWay, a free snow forecast site and iPhone app that ranks about 330 North American resorts by 7-day
> forecast snow, every 6 hours. Purgatory, Snowbowl, Brian Head, Lee Canyon, Sandia, Sipapu and Willamette Pass are
> all on it.
>
> I'd like to build a free Power Pass page that ranks your mountains by the snow coming this week, so a passholder in
> Phoenix or Albuquerque can see where to go Saturday.
>
> All I'd ask is a link to it for your passholders if you like it. Can I send you a preview?
>
> Thanks,
> Justin McKelvey
> https://snowway.app

(About 110 words with the sign-off.)

---

## 3. Snow Pass (Snow Partners)

**Verified.** https://mysnowpass.com/: Snow Pass $399.99 + processing fees, Snow Triple Play $199.99 + fees. "On sale
through Dec. 31" (no year shown). "Winter 26/27" lineup of 25 mountains in NY, NJ, CT, MA, ME, NH, Quebec, Nova Scotia,
Colorado and Wyoming. Footer: "©2026 Snow Pass, LLC", "A SnowPartners Product." SnowBrains (Aug 25, 2026) says the
Snow Pass itself is two days at each of 14 partners plus 30% off more days
(https://snowbrains.com/snow-pass-partner-resorts-2026-27/). The official page doesn't say which mountains are on
Snow Pass versus Triple Play.

**Contact.** Form at https://mysnowpass.com/contact-us/ (name, email, message). No email, phone or name published.
Facebook https://www.facebook.com/thesnowpass/, Instagram https://www.instagram.com/thesnowpass/.

**SnowWay coverage.** On SnowWay: Belleayre, HoliMont, Plattekill, Gore, Whiteface, Kissing Bridge, Mountain Creek,
Mount Southington, Jiminy Peak, Butternut, Cranmore, Monarch, Snow King. Not on SnowWay: Holiday Mountain, Oak
Mountain, Big SNOW American Dream (indoor), Blue Hills, Pleasant Mountain, Ski Martock and the Quebec mountains.

**Note.** It's a new pass (first season). A new pass may welcome a free planning tool more than an older one would.

**Subject (first line of the form):** A free snow ranking for Snow Pass holders

> Hi there,
>
> Congrats on the first season of Snow Pass. A two-day road trip pass across the Northeast is a fun idea.
>
> I build SnowWay, a free snow forecast site and iPhone app that ranks about 330 North American resorts by 7-day
> forecast snow, every 6 hours. Belleayre, Gore, Whiteface, Plattekill, Jiminy, Cranmore, Monarch, Snow King and
> more of your mountains are already on it.
>
> I'd like to build a free Snow Pass page that ranks your mountains by the snow coming this week, so your holders know
> which road trip to take. All I'd ask is a link for your passholders if you like it.
>
> Can I send you a preview?
>
> Thanks,
> Justin McKelvey
> https://snowway.app

(About 115 words.)

---

## 4. Powder Alliance

**Verified.** https://powderalliance.com/: a qualified season pass at one member resort gets "3 free days" at the
others. The page says it "now consists of 18 premier winter destinations spanning the Western United States" and lists:
Timberline, Eaglecrest, Mission Ridge, Mt Hood Ski Bowl, White Pass, Bear Valley, China Peak, Dodge Ridge, Mountain
High, Sierra-at-Tahoe, Mt Shasta Ski Park, Blacktail Mountain, Bogus Basin, Loveland, Silver Mountain, Ski Cooper,
Snow King, Angel Fire. The page itself doesn't name a season. Loveland's 2026-2027 pass post (Mar 24, 2026) lists
"100+ bonus days at 30+ partner resorts (including Powder Alliance)"
(https://skiloveland.com/lock-in-next-season-early-2026-2027-loveland-season-passes-are-on-sale/), so the program runs
this season.

**Contact.** https://powderalliance.com/contact: john@mthigh.com, 760-316-7803, 24510 CA-2, Wrightwood, CA 92397 (the
Mountain High address), plus a form (name, email, message). No full name given.

**SnowWay coverage.** 16 of 18: Timberline, Eaglecrest, Mission Ridge, Mount Hood Skibowl, White Pass, Bear Valley,
China Peak, Dodge Ridge, Mountain High, Sierra-at-Tahoe, Bogus Basin, Loveland, Silver Mountain, Ski Cooper, Snow King,
Angel Fire. Not on SnowWay: Mt Shasta Ski Park (no coordinates), Blacktail Mountain.

**Note.** It's not a pass you buy. It's a benefit of member resorts' season passes. So the "pass" page would be "where
to use your 3 free days this week". Which passes qualify varies by resort (Mission Ridge says only its Premier pass,
for 25/26).

**Subject:** Where to use your Powder Alliance days this week

> Hi John,
>
> I build SnowWay, a free snow forecast site and iPhone app that ranks about 330 North American resorts by 7-day
> forecast snow, every 6 hours. 16 of the 18 Powder Alliance mountains are already on it, from Mountain High and
> China Peak to Loveland and Snow King.
>
> I'd like to build a free Powder Alliance page that ranks your mountains by the snow coming this week, so
> passholders know where to use their 3 free days. All I'd ask is a link to it for your members if you like it.
>
> Would that be useful to the Alliance? Happy to send you a preview first.
>
> Thanks,
> Justin McKelvey
> https://snowway.app

(About 105 words.)

---

## Could not verify

- Mountain Collective: who owns it and a partnerships or media contact. Only support is published.
- Power Pass: 2026-27 prices, and who owns the pass (only implied by the mcp.ski link).
- Snow Pass: which mountains are on Snow Pass versus Triple Play on the official site, and the year on "On sale through
  Dec. 31."
- Powder Alliance: the official site doesn't name a season (Loveland's 2026-27 post confirms it), and "john" has no
  last name.
- Freedom Pass: no official site or 2026-27 partner list found. Left out.
- Power Pass, Snow Pass, Powder Alliance pages on SnowWay don't exist yet. The pitches offer to build them. Build only
  after someone says yes.
