// App Store screenshots for the native 2.0 app: a big headline over a real app screen on the dark SnowWay sky.
//   1. Capture raw screens on the 6.9" simulator (1320x2868) into a folder: powder, resort, near, crew, plan, og-baker
//   2. node script/store_shots/native_frames.cjs <iPhone raw folder> <out folder> [iPad raw folder]
// Writes one set per App Store Connect size: iPhone 6.9" (1320x2868, Apple scales it down for smaller iPhones),
// iPhone Duo outer (1398x2034) and inner (2007x2853), and iPad 13" (2064x2752). Duo outer uses the iPhone screens;
// Duo inner and iPad use the iPad screens, since the unfolded Duo lays the app out like an iPad.
// The lock screen text says what the real alert would: keep it in step with the captured forecast.
const fs = require("fs")
const path = require("path")
const { chromium } = require(process.env.PLAYWRIGHT || process.cwd() + "/tmp/ux-tools/node_modules/playwright")
const [raw, out, rawPad] = process.argv.slice(2)
const ALERT = { title: 'Mt. Baker: 50" in the next 7 days', body: 'Snow starts Monday around 5 PM. Tuesday is the big day, about 22".' }

const DEVICES = [
  { key: "ios2-6.9", W: 1320, H: 2868, raw, frame: "phone", h1: 122, sub: 50, top: 760, dw: 1060, pad: 170 },
  { key: "ios2-6.3", W: 1206, H: 2622, raw, frame: "phone", h1: 112, sub: 46, top: 700, dw: 968, pad: 156 },
  { key: "ios2-duo-outer", W: 1398, H: 2034, raw, frame: "phone", h1: 104, sub: 44, top: 540, dw: 940, pad: 120 },
  { key: "ios2-duo-inner", W: 2007, H: 2853, raw: rawPad, frame: "fold", h1: 150, sub: 60, top: 820, dw: 1700, pad: 190 },
  { key: "ios2-ipad-13", W: 2064, H: 2752, raw: rawPad, frame: "tablet", h1: 150, sub: 60, top: 780, dw: 1760, pad: 180 },
]

const uri = (file) => `data:image/png;base64,${fs.readFileSync(file).toString("base64")}`
const font = `data:font/woff2;base64,${fs.readFileSync("app/assets/fonts/plus-jakarta-sans-latin.woff2").toString("base64")}`
const icon = uri("public/icon.png")

// Headline (one word in cyan), the line under it, and what's on the phone.
const SLIDES = [
  { name: "powder", pop: [48, 905, 1272, 1640], h1: "Where's the <em>powder</em> this week?", sub: "Every ski resort ranked by the snow that's coming." },
  { name: "resort", pop: [20, 700, 1300, 1170], h1: "See the storm <em>before</em> it hits", sub: "Day by day and hour by hour, mid-mountain and summit." },
  { name: "alert", h1: "Know first when it <em>dumps</em>", sub: "An alert when a big storm lines up at your mountain.", lock: true },
  { name: "near", pop: [48, 690, 1272, 1245], h1: "The deepest snow <em>near you</em>", sub: "Every resort within a drive, most snow first." },
  { name: "crewdetail", pop: [48, 885, 1272, 1525], k: 1.1, h1: "Ski with your <em>whole crew</em>", sub: "One link for the group chat. See where you can all ski." },
  { name: "plan", pop: [48, 760, 1272, 1575], k: 1.1, h1: "Pick the <em>best weekend</em> to go", sub: "Pick your dates. We rank where the snow will be." },
]

const flakes = Array.from({ length: 90 }, (_, i) => {
  const r = ((i * 9301 + 49297) % 233280) / 233280, s = ((i * 4271 + 1237) % 1000) / 1000
  const size = 3 + (i % 5) * 1.6
  return `<span style="left:${(r * 100).toFixed(2)}%;top:${(s * 62).toFixed(2)}%;width:${size}px;height:${size}px;opacity:${0.25 + (i % 4) * 0.15}"></span>`
}).join("")

const ridge = `<svg class="ridge" viewBox="0 0 1320 700" preserveAspectRatio="none">
  <path d="M0 420 L150 300 L260 360 L420 180 L560 330 L700 230 L860 380 L1010 150 L1150 300 L1320 220 L1320 700 L0 700Z" fill="#1b2a44"/>
  <path d="M420 180 L470 225 L440 240 L400 205Z M1010 150 L1068 205 L1030 215 L985 180Z M700 230 L740 262 L690 266Z" fill="#e2f6ff" opacity=".85"/>
  <path d="M0 540 L180 430 L330 500 L520 380 L700 480 L900 400 L1100 500 L1320 420 L1320 700 L0 700Z" fill="#111c31"/>
</svg>`

const lockScreen = (d) => `<div class="lock" style="zoom:${(d.dw - 2 * bez(d)) / (d.frame === "phone" ? 1008 : 1500)}">
  <div class="wall"></div>
  <div class="clock"><div class="d">Monday, December 7</div><div class="t">9:41</div></div>
  <div class="note">
    <div class="hd"><img src="${icon}"><span>SNOWWAY</span><span>now</span></div>
    <b>${ALERT.title}</b>
    <p>${ALERT.body}</p>
    <img class="pic" src="${uri(path.join(raw, "og-baker.png"))}">
  </div>
  <div class="note small">
    <div class="hd"><img src="${icon}"><span>SNOWWAY</span><span>4d ago</span></div>
    <b>The Thursday Powder Report</b>
    <p>Mt. Baker, Whistler Blackcomb and Crystal Mountain lead the week.</p>
  </div></div>`

// The key card, lifted out of the phone: bigger, with a cyan glow, over the same spot on the screen.
const popOut = (s, d) => {
  if (!s.pop || d.frame !== "phone") return ""
  const [x1, y1, x2, y2] = s.pop, k = s.k || 1.24
  const f = (d.dw - 2 * bez(d)) / 1320 // screen pixels per capture pixel
  const w = (x2 - x1) * f * k, h = (y2 - y1) * f * k
  const left = (d.W - d.dw) / 2 + bez(d) + x1 * f - ((x2 - x1) * f * (k - 1)) / 2
  const top = d.top + bez(d) + y1 * f - 6 // grows down and sideways, never over the text above it
  const img = uri(path.join(d.raw, s.name + ".png"))
  return `<div class="pop" style="left:${left}px;top:${top}px;width:${w}px;height:${h}px;
    background-image:url(${img});background-size:${1320 * f * k}px auto;background-position:${-x1 * f * k}px ${-y1 * f * k}px;
    border-radius:${Math.round(34 * f * k)}px"></div>`
}

const bez = (d) => (d.frame === "phone" ? Math.round(d.dw * 0.0245) : Math.round(d.dw * 0.02))
const page = (s, d) => `<!doctype html><html><head><style>
@font-face { font-family: Jakarta; src: url(${font}) format("woff2"); font-weight: 200 800; }
* { box-sizing: border-box; margin: 0; padding: 0; }
body { width: ${d.W}px; height: ${d.H}px; overflow: hidden; font-family: Jakarta, sans-serif; color: #fff; position: relative;
  background: radial-gradient(120% 60% at 50% 0%, #1d3a5f 0%, #0f1f38 42%, #0b1426 100%); }
.flakes span { position: absolute; border-radius: 50%; background: #fff; }
.ridge { position: absolute; left: 0; bottom: 0; width: 100%; height: 900px; }
.copy { position: relative; z-index: 3; padding: ${d.pad}px 90px 0; text-align: center; }
h1 { text-wrap: balance; font-size: ${d.h1}px; line-height: 1.02; font-weight: 800; letter-spacing: -0.035em; }
h1 em { font-style: normal; background: linear-gradient(180deg, #fff 0%, #a5f3fc 45%, #22d3ee 100%);
  -webkit-background-clip: text; background-clip: text; color: transparent; }
.sub { text-wrap: balance; margin: ${Math.round(d.sub * 0.68)}px auto 0; max-width: ${Math.round(d.W * 0.76)}px; font-size: ${d.sub}px; line-height: 1.3; color: #b8c7dc; font-weight: 600; }
.phone { position: absolute; z-index: 2; left: 50%; transform: translateX(-50%); top: ${d.top}px; width: ${d.dw}px;
  height: ${d.H - d.top + 200}px; border-radius: ${d.frame === "phone" ? Math.round(d.dw * 0.142) : Math.round(d.dw * 0.05)}px;
  background: #05080f; padding: ${bez(d)}px;
  box-shadow: 0 0 0 5px #2b3a52, 0 60px 160px rgba(0,0,0,.65), 0 0 260px rgba(34,211,238,.16); }
.screen { position: relative; width: 100%; height: 100%;
  border-radius: ${d.frame === "phone" ? Math.round(d.dw * 0.119) : Math.round(d.dw * 0.035)}px; overflow: hidden; background: #0f172a; }
.screen > img.app { width: 100%; display: block; }
.pop { position: absolute; z-index: 5; background-repeat: no-repeat;
  box-shadow: 0 0 0 3px rgba(103,232,249,.55), 0 30px 90px rgba(0,0,0,.55), 0 0 140px rgba(34,211,238,.45); }
.halo { position: absolute; z-index: 1; left: 50%; transform: translateX(-50%); width: 120%; height: 900px; top: ${d.top - 200}px;
  background: radial-gradient(50% 50% at 50% 50%, rgba(34,211,238,.22), rgba(34,211,238,0)); pointer-events: none; }
.crease { position: absolute; z-index: 4; top: 0; bottom: 0; left: 50%; width: 3px; transform: translateX(-50%);
  background: linear-gradient(90deg, rgba(0,0,0,.25), rgba(255,255,255,.08), rgba(0,0,0,.25)); }
.lock { position: absolute; top: 0; left: 0; width: ${d.frame === "phone" ? 1008 : 1500}px; height: 4000px; }
.lock .note { max-width: 940px; margin-left: auto; margin-right: auto; }
.wall { position: absolute; inset: 0; background: linear-gradient(180deg, #1c3d66 0%, #0f1f38 55%, #0a1324 100%); }
.clock { position: relative; text-align: center; padding-top: 150px; }
.clock .d { font-size: 46px; font-weight: 600; color: #dbe7f5; }
.clock .t { font-size: 230px; font-weight: 700; line-height: 1; letter-spacing: -6px; }
.note { position: relative; margin: 60px 34px 0; border-radius: 60px; background: rgba(40,56,82,.82); padding: 36px 38px 38px;
  box-shadow: 0 20px 60px rgba(0,0,0,.35); }
.note .hd { display: flex; align-items: center; gap: 20px; font-size: 32px; color: #c6d3e4; font-weight: 700; letter-spacing: .04em; }
.note .hd img { width: 58px; height: 58px; border-radius: 15px; }
.note .hd span:last-child { margin-left: auto; font-weight: 500; letter-spacing: 0; }
.note b { display: block; font-size: 44px; margin-top: 22px; line-height: 1.2; }
.note p { font-size: 39px; color: #e2e8f0; margin-top: 10px; line-height: 1.3; }
.note .pic { width: 100%; border-radius: 34px; margin-top: 28px; display: block; }
.note.small { margin-top: 30px; opacity: .9; }
.acts { margin: 16px 34px 0; border-radius: 46px; overflow: hidden; background: rgba(40,56,82,.82); }
.acts div { padding: 36px 42px; font-size: 42px; font-weight: 600; border-top: 2px solid rgba(148,163,184,.2); }
.acts div:first-child { border-top: 0; }
</style></head><body>
<div class="flakes">${flakes}</div>${ridge}<div class="halo"></div>
<div class="copy"><h1>${s.h1}</h1><div class="sub">${s.sub}</div></div>
<div class="phone"><div class="screen">${s.lock ? lockScreen(d) : `<img class="app" src="${uri(path.join(d.raw, s.name + ".png"))}">`}${d.frame === "fold" ? '<div class="crease"></div>' : ""}</div></div>${popOut(s, d)}
</body></html>`

;(async () => {
  fs.mkdirSync(out, { recursive: true })
  const browser = await chromium.launch()
  for (const d of DEVICES) {
    if (!d.raw) continue
    const tab = await browser.newPage({ viewport: { width: d.W, height: d.H } })
    for (const [i, s] of SLIDES.entries()) {
      await tab.setContent(page(s, d), { waitUntil: "load" })
      await tab.evaluate(() => document.fonts.ready)
      const file = path.join(out, `${d.key}-${i + 1}-${s.name.replace("crewdetail", "crew")}.png`)
      await tab.screenshot({ path: file })
      console.log(file)
    }
    await tab.close()
  }
  await browser.close()
})()
