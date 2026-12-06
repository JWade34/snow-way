// App Store screenshots for the native 2.0 app: a big headline over a real app screen on the dark SnowWay sky.
//   1. Capture raw screens on the 6.9" simulator (1320x2868) into a folder: powder, resort, near, crew, plan, og-baker
//   2. node script/store_shots/native_frames.cjs <raw folder> <out folder>
// Writes ios2-6.9-<n>-<name>.png at 1320x2868 (Apple scales the 6.9" set down for smaller iPhones).
const fs = require("fs")
const path = require("path")
const { chromium } = require(process.env.PLAYWRIGHT || process.cwd() + "/tmp/ux-tools/node_modules/playwright")
const [raw, out] = process.argv.slice(2)
const W = 1320, H = 2868

const uri = (file) => `data:image/png;base64,${fs.readFileSync(file).toString("base64")}`
const font = `data:font/woff2;base64,${fs.readFileSync("app/assets/fonts/plus-jakarta-sans-latin.woff2").toString("base64")}`
const icon = uri("public/icon.png")

// Headline (one word in cyan), the line under it, and what's on the phone.
const SLIDES = [
  { name: "powder", h1: "Where's the <em>powder</em> this week?", sub: "Every ski resort ranked by the snow that's coming." },
  { name: "resort", h1: "See the storm <em>before</em> it hits", sub: "Day by day and hour by hour, mid-mountain and summit." },
  { name: "alert", h1: "Know first when it <em>dumps</em>", sub: "An alert when a big storm lines up at your mountain.", lock: true },
  { name: "near", h1: "The deepest snow <em>near you</em>", sub: "Every resort within a drive, most snow first." },
  { name: "crewdetail", h1: "Ski with your <em>whole crew</em>", sub: "One link for the group chat. See where you can all ski." },
  { name: "plan", h1: "Pick the <em>best weekend</em> to go", sub: "Pick your dates. We rank where the snow will be." },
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

const lockScreen = () => `
  <div class="wall"></div>
  <div class="clock"><div class="d">Monday, December 7</div><div class="t">9:41</div></div>
  <div class="note">
    <div class="hd"><img src="${icon}"><span>SNOWWAY</span><span>now</span></div>
    <b>Mt. Baker: 42" in the next 7 days</b>
    <p>Snow starts Monday around 5 PM. Thursday is the big day, about 16".</p>
    <img class="pic" src="${uri(path.join(raw, "og-baker.png"))}">
  </div>
  <div class="note small">
    <div class="hd"><img src="${icon}"><span>SNOWWAY</span><span>4d ago</span></div>
    <b>The Thursday Powder Report</b>
    <p>Mt. Baker, Whistler Blackcomb and Timberline lead the week.</p>
  </div>`

const page = (s) => `<!doctype html><html><head><style>
@font-face { font-family: Jakarta; src: url(${font}) format("woff2"); font-weight: 200 800; }
* { box-sizing: border-box; margin: 0; padding: 0; }
body { width: ${W}px; height: ${H}px; overflow: hidden; font-family: Jakarta, sans-serif; color: #fff; position: relative;
  background: radial-gradient(120% 60% at 50% 0%, #1d3a5f 0%, #0f1f38 42%, #0b1426 100%); }
.flakes span { position: absolute; border-radius: 50%; background: #fff; }
.ridge { position: absolute; left: 0; bottom: 0; width: 100%; height: 900px; }
.copy { position: relative; z-index: 3; padding: 170px 90px 0; text-align: center; }
h1 { text-wrap: balance; font-size: 122px; line-height: 1.02; font-weight: 800; letter-spacing: -0.035em; }
h1 em { font-style: normal; background: linear-gradient(180deg, #fff 0%, #a5f3fc 45%, #22d3ee 100%);
  -webkit-background-clip: text; background-clip: text; color: transparent; }
.sub { text-wrap: balance; margin: 34px auto 0; max-width: 1000px; font-size: 50px; line-height: 1.3; color: #b8c7dc; font-weight: 600; }
.phone { position: absolute; z-index: 2; left: 50%; transform: translateX(-50%); top: 860px; width: 1060px; height: 2300px;
  border-radius: 150px; background: #05080f; padding: 26px;
  box-shadow: 0 0 0 5px #2b3a52, 0 60px 160px rgba(0,0,0,.65), 0 0 260px rgba(34,211,238,.16); }
.screen { position: relative; width: 100%; height: 100%; border-radius: 126px; overflow: hidden; background: #0f172a; }
.screen > img.app { width: 100%; display: block; }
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
<div class="flakes">${flakes}</div>${ridge}
<div class="copy"><h1>${s.h1}</h1><div class="sub">${s.sub}</div></div>
<div class="phone"><div class="screen">${s.lock ? lockScreen() : `<img class="app" src="${uri(path.join(raw, s.name + ".png"))}">`}</div></div>
</body></html>`

;(async () => {
  fs.mkdirSync(out, { recursive: true })
  const browser = await chromium.launch()
  const tab = await browser.newPage({ viewport: { width: W, height: H } })
  for (const [i, s] of SLIDES.entries()) {
    await tab.setContent(page(s), { waitUntil: "load" })
    await tab.evaluate(() => document.fonts.ready)
    const file = path.join(out, `ios2-6.9-${i + 1}-${s.name.replace("crewdetail", "crew")}.png`)
    await tab.screenshot({ path: file })
    console.log(file)
  }
  await browser.close()
})()
