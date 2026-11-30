// Builds the App Store and Google Play screenshots: a bold headline over a real app screen (or a faithful mockup of
// a notification, widget, Siri or Watch screen, which a browser can't capture).
//   node script/store_shots/capture.cjs https://snowway.app tmp/store_shots/raw   (real screens + data first)
//   node script/store_shots/frames.cjs tmp/store_shots/raw docs/store-assets/app
const fs = require("fs")
const path = require("path")
const { chromium } = require(process.cwd() + "/tmp/ux-tools/node_modules/playwright")
const [raw, out] = process.argv.slice(2)

const dataUri = (file) => `data:image/png;base64,${fs.readFileSync(file).toString("base64")}`
const shot = (name) => dataUri(path.join(raw, `${name}.png`))
const font = `data:font/woff2;base64,${fs.readFileSync("app/assets/fonts/plus-jakarta-sans-latin.woff2").toString("base64")}`
const icon = dataUri("public/icon.png")
const powder = JSON.parse(fs.readFileSync(path.join(raw, "powder.json"))).resorts
const epic = JSON.parse(fs.readFileSync(path.join(raw, "powder-epic.json"))).resorts
const og = dataUri(path.join(raw, "og-baker.png"))
const short = (n) => n.replace(/ \(.*\)$/, "").replace(" Alpine Resort", "")

const css = `
@font-face { font-family: Jakarta; src: url(${font}) format("woff2"); font-weight: 200 800; }
* { box-sizing: border-box; margin: 0; padding: 0; }
body { width: var(--w); height: var(--h); overflow: hidden; font-family: Jakarta, -apple-system, sans-serif; color: #fff;
  background: radial-gradient(120% 70% at 50% 0%, #12385a 0%, #0b1a33 45%, #070f1f 100%); position: relative; }
.flakes span { position: absolute; border-radius: 50%; background: #fff; }
.ridge { position: absolute; left: 0; right: 0; bottom: 0; height: 45%; opacity: .5; }
.copy { position: relative; z-index: 2; padding: calc(var(--h) * .065) 28px 0; text-align: center; }
h1 { font-size: var(--h1); line-height: 1.04; font-weight: 800; letter-spacing: -.02em; }
h1 em { font-style: normal; color: #67e8f9; }
.sub { margin-top: 12px; font-size: var(--sub); line-height: 1.35; color: #cbd5e1; font-weight: 500; }
.phone { position: absolute; z-index: 1; left: 50%; transform: translateX(-50%); top: var(--phone-top); width: var(--phone-w);
  height: calc(var(--h) - var(--phone-top) + 60px); border-radius: 54px; background: #0b1220; padding: 11px;
  box-shadow: 0 0 0 2px #334155, 0 30px 80px rgba(0,0,0,.6), 0 0 120px rgba(34,211,238,.18); }
.screen { position: relative; width: 100%; height: 100%; border-radius: 44px; overflow: hidden; background: #0f172a; }
.status { height: 46px; display: flex; align-items: center; justify-content: space-between; padding: 6px 30px 0; font-size: 15px; font-weight: 700; }
.island { position: absolute; top: 11px; left: 50%; transform: translateX(-50%); width: 104px; height: 31px; border-radius: 20px; background: #000; z-index: 5; }
.status i { font-style: normal; letter-spacing: 1px; font-size: 12px; }
.screen img.app { width: 100%; display: block; }
/* lock screen */
.wall { position: absolute; inset: 0; background:
  linear-gradient(180deg, rgba(8,20,40,.2), rgba(8,20,40,.75)),
  radial-gradient(90% 50% at 50% 100%, #dbeafe 0%, #93c5fd 18%, transparent 40%),
  linear-gradient(160deg, #1e3a8a 0%, #0f172a 60%, #0b1220 100%); }
.mtn { position: absolute; left: 0; right: 0; bottom: 0; height: 55%; }
.clock { position: relative; text-align: center; margin-top: 18px; }
.clock .d { font-size: 17px; font-weight: 600; color: #e2e8f0; }
.clock .t { font-size: 86px; font-weight: 700; line-height: 1; letter-spacing: -2px; }
.note { position: relative; margin: 12px 12px 0; border-radius: 24px; background: rgba(30,41,59,.72); backdrop-filter: blur(20px);
  padding: 13px 14px; box-shadow: 0 6px 20px rgba(0,0,0,.25); }
.note .hd { display: flex; align-items: center; gap: 8px; font-size: 12px; color: #cbd5e1; font-weight: 600; letter-spacing: .02em; }
.note .hd img { width: 22px; height: 22px; border-radius: 6px; }
.note .hd span:last-child { margin-left: auto; font-weight: 500; }
.note b { display: block; font-size: 15px; margin-top: 7px; }
.note .st { font-size: 13px; color: #a5f3fc; font-weight: 600; margin-top: 1px; }
.note p { font-size: 14px; color: #e2e8f0; margin-top: 3px; line-height: 1.3; }
.note .pic { width: 100%; border-radius: 14px; margin-top: 10px; display: block; }
.acts { margin: 6px 12px 0; border-radius: 18px; overflow: hidden; background: rgba(30,41,59,.72); }
.acts div { padding: 13px 16px; font-size: 15px; font-weight: 600; border-top: 1px solid rgba(148,163,184,.2); display: flex; justify-content: space-between; }
.acts div:first-child { border-top: 0; }
/* widgets */
.home { position: absolute; inset: 0; background: linear-gradient(170deg, #0c4a6e 0%, #1e3a8a 45%, #0f172a 100%); }
.wgrid { padding: 64px 22px 0; display: grid; grid-template-columns: 1fr 1fr; gap: 20px; }
.w { background: #0f172a; border-radius: 26px; padding: 16px; box-shadow: 0 10px 30px rgba(0,0,0,.35); }
.w.med { grid-column: span 2; }
.w h4 { font-size: 12px; letter-spacing: .08em; color: #67e8f9; font-weight: 800; display: flex; justify-content: space-between; align-items: center; }
.w h4 span { color: #0f172a; background: #67e8f9; border-radius: 99px; padding: 3px 9px; font-size: 11px; letter-spacing: 0; }
.w .row { display: flex; justify-content: space-between; align-items: baseline; margin-top: 10px; font-size: 15px; font-weight: 700; }
.w .row small { display: block; font-size: 11px; color: #94a3b8; font-weight: 500; }
.w .row em { font-style: normal; color: #67e8f9; font-size: 22px; font-weight: 800; }
.w.sm .big { font-size: 46px; font-weight: 800; color: #67e8f9; line-height: 1; margin-top: 12px; }
.w.sm .nm { font-size: 15px; font-weight: 700; margin-top: 6px; }
.w.sm .lb { font-size: 11px; color: #94a3b8; }
.apps { display: grid; grid-template-columns: repeat(2, 1fr); gap: 16px; align-content: start; }
.app-i { width: 64px; height: 64px; border-radius: 15px; margin: 0 auto; }
.app-l { font-size: 11px; text-align: center; margin-top: 5px; color: #e2e8f0; }
.ctrl { grid-column: span 2; display: flex; gap: 14px; align-items: center; background: rgba(15,23,42,.65); border-radius: 26px; padding: 14px 16px; }
.ctrl .c { width: 54px; height: 54px; border-radius: 50%; background: #67e8f9; display: grid; place-items: center; color: #0f172a; font-size: 26px; font-weight: 800; }
.ctrl b { font-size: 15px; } .ctrl p { font-size: 12px; color: #94a3b8; }
/* siri + watch */
.siri { position: absolute; inset: 0; background: linear-gradient(180deg, #111827, #0b1220); }
.ask { margin: 70px 18px 0; text-align: right; }
.ask span { display: inline-block; background: #334155; padding: 12px 16px; border-radius: 22px 22px 6px 22px; font-size: 17px; font-weight: 600; }
.card { margin: 16px 14px 0; background: #0f172a; border: 1px solid #1e293b; border-radius: 26px; padding: 16px; }
.card .hd { display: flex; align-items: center; gap: 8px; font-size: 12px; color: #94a3b8; font-weight: 700; letter-spacing: .05em; }
.card .hd img { width: 22px; height: 22px; border-radius: 6px; }
.card .say { font-size: 15px; margin-top: 10px; line-height: 1.35; color: #e2e8f0; }
.orb { position: absolute; left: 50%; bottom: 120px; transform: translateX(-50%); width: 84px; height: 84px; border-radius: 50%;
  background: conic-gradient(from 0deg, #22d3ee, #a78bfa, #f472b6, #22d3ee); filter: blur(1px); box-shadow: 0 0 60px rgba(167,139,250,.6); }
.watch { position: absolute; z-index: 3; right: calc(50% - var(--phone-w) / 2 - 34px); top: calc(var(--phone-top) + 450px); width: 190px; height: 232px;
  border-radius: 54px; background: #111; padding: 14px; box-shadow: 0 0 0 3px #3f3f46, 0 25px 60px rgba(0,0,0,.7); }
.watch::before { content: ""; position: absolute; right: -9px; top: 58px; width: 9px; height: 34px; border-radius: 4px; background: #52525b; }
.wscreen { width: 100%; height: 100%; border-radius: 40px; background: #000; padding: 16px 12px; overflow: hidden; }
.wscreen h5 { font-size: 19px; font-weight: 800; color: #67e8f9; }
.wrow { background: #1c1c1e; border-radius: 14px; padding: 8px 10px; margin-top: 7px; display: flex; justify-content: space-between; align-items: center; }
.wrow b { font-size: 12.5px; } .wrow small { display: block; font-size: 9.5px; color: #a1a1aa; }
.wrow em { font-style: normal; font-weight: 800; color: #67e8f9; font-size: 17px; }
/* free */
.free { position: relative; z-index: 2; margin: 34px 30px 0; display: grid; gap: 14px; }
.free div { display: flex; gap: 14px; align-items: center; background: rgba(15,23,42,.7); border: 1px solid #1e293b; border-radius: 20px; padding: 16px 18px; font-size: 17px; font-weight: 700; }
.free div span:first-child { font-size: 26px; }
.free div small { display: block; font-size: 13px; color: #94a3b8; font-weight: 500; }
.bigicon { display: block; margin: 0 auto; width: 120px; height: 120px; border-radius: 28px; box-shadow: 0 20px 60px rgba(34,211,238,.35); }
`

const ridge = `<svg class="ridge" viewBox="0 0 440 400" preserveAspectRatio="none"><path d="M0 260 L70 170 L120 220 L190 110 L250 190 L300 140 L370 230 L440 160 L440 400 L0 400Z" fill="#0b2540"/><path d="M0 320 L90 240 L160 300 L230 210 L310 290 L380 240 L440 280 L440 400 L0 400Z" fill="#081a30"/></svg>`
function flakes(n, seed) {
  let x = seed, s = ""
  const r = () => ((x = (x * 9301 + 49297) % 233280) / 233280)
  for (let i = 0; i < n; i++) { const z = 1 + r() * 3; s += `<span style="left:${r() * 100}%;top:${r() * 100}%;width:${z}px;height:${z}px;opacity:${0.15 + r() * 0.5}"></span>` }
  return `<div class="flakes">${s}</div>`
}
const status = (dark = false) => `<div class="island"></div><div class="status" style="${dark ? "" : "background:#0f172a"}"><span>9:41</span><svg width="74" height="14" viewBox="0 0 74 14" fill="#fff"><rect x="0" y="9" width="3.5" height="5" rx="1"/><rect x="5.5" y="6.5" width="3.5" height="7.5" rx="1"/><rect x="11" y="4" width="3.5" height="10" rx="1"/><rect x="16.5" y="1" width="3.5" height="13" rx="1"/><path d="M33 13.5l2.6-2.9a3.6 3.6 0 0 0-5.2 0zM28.3 8.4a6.6 6.6 0 0 1 9.4 0l1.6-1.8a9 9 0 0 0-12.6 0zM25 5a11.3 11.3 0 0 1 16 0l1.6-1.8a13.7 13.7 0 0 0-19.2 0z"/><rect x="48" y="1.5" width="22" height="11" rx="3" fill="none" stroke="#fff" stroke-opacity=".5"/><rect x="50" y="3.5" width="18" height="7" rx="1.5"/><rect x="71" y="5" width="2" height="4" rx="1" fill-opacity=".5"/></svg></div>`
const phone = (inner) => `<div class="phone"><div class="screen">${inner}</div></div>`
const appScreen = (name) => phone(`${status()}<img class="app" src="${shot(name)}">`)

const lock = phone(`<div class="wall"></div><svg class="mtn" viewBox="0 0 400 300" preserveAspectRatio="none"><path d="M0 170 L80 80 L140 140 L210 40 L280 130 L340 90 L400 150 L400 300 L0 300Z" fill="#e2e8f0" opacity=".9"/><path d="M0 220 L100 150 L180 210 L260 140 L340 200 L400 170 L400 300 L0 300Z" fill="#94a3b8" opacity=".55"/></svg>
  ${status(true)}
  <div class="clock"><div class="d">Saturday, November 28</div><div class="t">9:41</div></div>
  <div class="note"><div class="hd"><img src="${icon}"><span>SNOW WAY</span><span>now</span></div>
    <b>Mt. Baker: 12" in the next 3 days</b><div class="st">Powder alert · Washington</div>
    <p>Biggest day is Monday. Rooms go fast on powder weeks.</p><img class="pic" src="${og}"></div>
  <div class="acts"><div>See forecast <span>❄︎</span></div><div>Places to stay <span>⌂</span></div></div>
  <div class="note" style="margin-top:12px"><div class="hd"><img src="${icon}"><span>SNOW WAY</span><span>2h ago</span></div>
    <b>Powder Hounds: Whistler gets 10" this week</b><p>A resort your whole crew can ski.</p></div>`)

const top3 = powder.slice(0, 3)
const widgets = phone(`<div class="home"></div>${status(true)}
  <div class="wgrid" style="position:relative">
    <div class="w med"><h4>POWDER NOW <span>Next 7 days</span></h4>
      ${top3.map((r) => `<div class="row"><div>${short(r.name)}<small>${r.region}</small></div><em>${r.next_7_days_in}"</em></div>`).join("")}</div>
    <div class="w sm"><div class="lb">MY RESORT</div><div class="big">${powder[1].next_7_days_in}"</div><div class="nm">${short(powder[1].name)}</div><div class="lb">next 7 days</div></div>
    <div class="apps"><div><img class="app-i" src="${icon}"><div class="app-l">Snow Way</div></div>
      <div><div class="app-i" style="background:linear-gradient(135deg,#334155,#1e293b)"></div><div class="app-l">Maps</div></div>
      <div><div class="app-i" style="background:linear-gradient(135deg,#475569,#334155)"></div><div class="app-l">Photos</div></div>
      <div><div class="app-i" style="background:linear-gradient(135deg,#334155,#0f172a)"></div><div class="app-l">Music</div></div></div>
    <div class="ctrl"><div class="c">❄︎</div><div><b>Where's the powder</b><p>Control Center · Lock Screen · Action button</p></div></div>
  </div>`)

const siri = phone(`<div class="siri"></div>${status(true)}<div style="position:relative">
  <div class="ask"><span>Where's the powder in Snow Way?</span></div>
  <div class="card"><div class="hd"><img src="${icon}">SNOW WAY · EPIC PASS</div>
    ${epic.slice(0, 3).map((r) => `<div class="row" style="display:flex;justify-content:space-between;margin-top:10px;font-weight:700;font-size:16px"><span>${short(r.name)}</span><span style="color:#67e8f9;font-weight:800">${r.next_7_days_in}"</span></div>`).join("")}
    <div class="say">${short(epic[0].name)} is forecast to get ${epic[0].next_3_days_in} inches in the next 3 days and ${epic[0].next_7_days_in} inches in the next 7 days.</div></div></div>
  <div class="orb"></div>`)
const watch = `<div class="watch"><div class="wscreen"><h5>Powder</h5>
  ${epic.slice(0, 3).map((r, i) => `<div class="wrow"><div><b>${i + 1}. ${short(r.name).split(" ")[0]}</b><small>${r.region.split(",")[0]}</small></div><em>${r.next_7_days_in}"</em></div>`).join("")}</div></div>`

const slides = [
  { file: "1-powder", h: `Where's the <em>powder</em> this week?`, s: "214 ski resorts ranked by the snow coming in the next 7 days.", body: appScreen("home") },
  { file: "2-alerts", iosOnly: true, h: `Powder alerts <em>before</em> the storm`, s: "Pick your mountain. We'll tell you when it's about to dump.", body: lock },
  { file: "3-widgets", iosOnly: true, h: `Snow on your <em>Home Screen</em>`, s: "Widgets, Lock Screen and Control Center. One glance.", body: widgets },
  { file: "4-crew", h: `Find where your <em>crew</em> can all ski`, s: "One link for the group chat. Everyone adds their pass.", body: appScreen("crew") },
  { file: "5-resort", h: `Every resort, <em>every inch</em>`, s: "7 and 14-day snow, summit totals, hourly weather.", body: appScreen("resort") },
  { file: "6-siri-watch", iosOnly: true, h: `Ask Siri. <em>Glance</em> at your Watch.`, s: "“Where's the powder in Snow Way?”", body: siri + watch },
  { file: "7-trip", h: `Plan the trip <em>anywhere</em>`, s: "Resorts near you, or near Vail, Denver or Tahoe.", body: appScreen("near") },
  { file: "8-free", h: `<em>Free.</em> No account. No paywall.`, s: "Built by a skier who wanted one simple answer.", body: `
    <img class="bigicon" src="${icon}" style="position:relative;z-index:2;margin-top:34px">
    <div class="free">
      <div><span>❄️</span><span>214 resorts<small>North America, Japan, Europe, Southern Hemisphere</small></span></div>
      <div><span>🎟️</span><span>Epic, Ikon, Indy, Mountain Collective<small>See the powder on your pass</small></span></div>
      <div><span>🔔</span><span>Powder alerts<small>Only when a big storm lines up</small></span></div>
      <div class="ios"><span>⌚</span><span>Widgets, Siri and Apple Watch<small>Snow at a glance, anywhere</small></span></div>
      <div class="play"><span>👥</span><span>Ski crews<small>One link shows where your whole group can ski</small></span></div>
    </div>` },
]

const formats = [
  // App Store Connect's main iPhone slot (6.1"/6.3", Dynamic Island) takes 1206x2622; it scales down for older phones.
  { key: "ios-6.3", w: 402, h: 874, scale: 3, vars: "--h1:37px;--sub:16px;--phone-top:242px;--phone-w:320px" },
  { key: "ios-6.9", w: 440, h: 956, scale: 3, vars: "--h1:40px;--sub:17px;--phone-top:262px;--phone-w:350px" },
  { key: "play-phone", w: 360, h: 640, scale: 3, vars: "--h1:31px;--sub:14px;--phone-top:196px;--phone-w:268px" },
  // iPhone Duo: outer display 1398x2034, inner display 2007x2853 (App Store Connect screenshot specs).
  { key: "ios-duo-outer", w: 466, h: 678, scale: 3, vars: "--h1:34px;--sub:15px;--phone-top:196px;--phone-w:300px" },
  { key: "ios-duo-inner", w: 669, h: 951, scale: 3, vars: "--h1:46px;--sub:19px;--phone-top:262px;--phone-w:380px" },
]

// Product page "Header" (21:9, 3840x1646, PNG) and "Search Results" (3:2, 3840x2560) creative assets. Apple crops
// these on different screens, so the words and icon sit inside the art safe area (header 1646x661, search 2168x1030,
// centered); the phones on the sides are decoration that may be cut off.
const heroes = [
  { file: "app-store-header.png", w: 1920, h: 823, safe: [823, 330], h1: 50, sub: 19, icon: 84, phoneW: 270, phoneTop: 150 },
  { file: "app-store-search-results.png", w: 1920, h: 1280, safe: [1084, 515], h1: 62, sub: 23, icon: 104, phoneW: 360, phoneTop: 230, outerOnly: true },
]
const heroCss = `
.hero { position: absolute; inset: 0; }
.hero .side { position: absolute; width: var(--pw); height: calc(var(--pw) * 2.17); top: var(--pt); border-radius: 54px; background: #0b1220;
  padding: 11px; box-shadow: 0 0 0 2px #334155, 0 30px 80px rgba(0,0,0,.6), 0 0 120px rgba(34,211,238,.18); }
.hero .side .screen { border-radius: 44px; }
.hero .safe { position: absolute; left: 50%; top: 50%; transform: translate(-50%, -50%); width: var(--sw); height: var(--sh);
  display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center; z-index: 3; }
.hero .safe h1 { font-size: var(--h1); }
.hero .safe .sub { font-size: var(--sub); max-width: 92%; }
.hero .safe img { width: var(--icon); height: var(--icon); border-radius: 22%; margin-bottom: 18px; box-shadow: 0 20px 60px rgba(34,211,238,.35); }
.hero .glow { position: absolute; left: 50%; top: 50%; width: 70%; height: 90%; transform: translate(-50%, -50%);
  background: radial-gradient(closest-side, rgba(7,15,31,.92), rgba(7,15,31,0)); z-index: 2; }
`
const side = (name, style) => `<div class="side" style="${style}"><div class="screen">${status()}<img class="app" src="${shot(name)}"></div></div>`

;(async () => {
  fs.mkdirSync(out, { recursive: true })
  const b = await chromium.launch()
  for (const f of formats) {
    const pg = await b.newPage({ viewport: { width: f.w, height: f.h }, deviceScaleFactor: f.scale })
    // Play shows only what the Android app has: no Siri, Apple Watch or iPhone widgets.
    const set = f.key === "play-phone" ? slides.filter((s) => !s.iosOnly) : slides
    for (const [i, s] of set.entries()) {
      // Play phones are shorter: the Watch shrinks and moves up.
      const extra = (f.key === "play-phone" ? ".ios{display:none!important}" : ".play{display:none!important}") + (f.key === "ios-6.3" ? ".watch{transform:scale(.9);transform-origin:top right}" : "")
      await pg.setContent(`<!doctype html><html><head><style>${css}${extra}</style></head>
        <body style="--w:${f.w}px;--h:${f.h}px;${f.vars}">${flakes(70, i + 7)}${ridge}
        <div class="copy"><h1>${s.h}</h1><p class="sub">${s.s}</p></div>${s.body}</body></html>`, { waitUntil: "load" })
      await pg.evaluate(() => document.fonts.ready)
      await pg.screenshot({ path: path.join(out, `${f.key}-${i + 1}-${s.file.replace(/^\d+-/, "")}.png`) })
    }
    await pg.close()
  }
  for (const [i, x] of heroes.entries()) {
    const pg = await b.newPage({ viewport: { width: x.w, height: x.h }, deviceScaleFactor: 2 })
    const edge = Math.round(x.w * 0.03), tilt = (d) => `transform: rotate(${d}deg)`
    await pg.setContent(`<!doctype html><html><head><style>${css}${heroCss}</style></head>
      <body style="--w:${x.w}px;--h:${x.h}px;--pw:${x.phoneW}px;--pt:${x.phoneTop}px;--sw:${x.safe[0]}px;--sh:${x.safe[1]}px;--h1:${x.h1}px;--sub:${x.sub}px;--icon:${x.icon}px">
      ${flakes(160, i + 21)}${ridge}<div class="hero">
        ${side("home", `left:${edge}px;${tilt(-6)}`)}${x.outerOnly ? "" : side("crew", `left:${edge + x.phoneW * 0.95}px;top:calc(var(--pt) + 60px);${tilt(-2)}`)}
        ${x.outerOnly ? "" : side("resort", `right:${edge + x.phoneW * 0.95}px;top:calc(var(--pt) + 60px);${tilt(2)}`)}${side("near", `right:${edge}px;${tilt(6)}`)}
        <div class="glow"></div>
        <div class="safe"><img src="${icon}"><h1>Where's the <em>powder</em> this week?</h1>
          <p class="sub">214 ski resorts ranked by the snow coming in the next 7 days. Free, no account.</p></div>
      </div></body></html>`, { waitUntil: "load" })
    await pg.evaluate(() => document.fonts.ready)
    await pg.screenshot({ path: path.join(out, x.file) })
    await pg.close()
  }
  await b.close()
  console.log("done", out)
})()
