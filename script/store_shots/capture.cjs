// Captures real Snow Way app screens (iPhone app user agent, 6.9" size) for App Store screenshots.
//   CREW_PATH=/crew/xxxxxxxx node script/store_shots/capture.cjs https://snowway.app tmp/store_shots/raw
const { chromium } = require(process.cwd() + "/tmp/ux-tools/node_modules/playwright")
const [base, out] = process.argv.slice(2)
const shots = [
  { name: "home", path: "/" },
  { name: "resort", path: "/resorts/mt-baker" },
  { name: "rankings", path: "/resorts" },
  { name: "crew", path: process.env.CREW_PATH || "/crew/pwdrhnds", claim: "Sam", scrollTo: "main ol", offset: -150 },
  { name: "near", path: "/ski-resorts-near-me", near: { lat: 39.64, lon: -106.37, label: "Vail" } },
]
;(async () => {
  const b = await chromium.launch()
  for (const s of shots) {
    // A fresh context per screen, so the site's service worker never serves a page without the app user agent.
    const ctx = await b.newContext({ viewport: { width: 440, height: 956 }, deviceScaleFactor: 3, userAgent: "Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) SnowWayApp/1.0 (iOS)" })
    await ctx.addInitScript((near) => {
      const push = { checkPermissions: async () => ({ receive: "prompt" }), addListener: async () => ({ remove() {} }) }
      const anyfn = () => new Proxy(function () {}, { get: (t, k) => (k === "then" ? undefined : () => Promise.resolve({ countryCode: "USA" })), apply: () => Promise.resolve({}) })
      window.Capacitor = { isNativePlatform: () => true, Plugins: new Proxy({}, { get: (t, k) => (k === "PushNotifications" ? push : anyfn()) }) }
      if (near) localStorage.setItem("snowway_near_me", JSON.stringify({ ...near, at: Date.now() }))
    }, s.near || null)
    const pg = await ctx.newPage()
    await pg.goto(base + s.path, { waitUntil: "networkidle" })
    if (s.claim) { await pg.click(`button[name=member_id]:text-is("${s.claim}")`); await pg.waitForLoadState("networkidle") }
    await pg.addStyleTag({ content: "*{scroll-behavior:auto!important} [data-controller=snowflakes] [data-snowflakes-target]{display:none}" })
    if (s.scrollTo) await pg.evaluate(([sel, off]) => { const el = document.querySelector(sel); if (el) window.scrollTo(0, el.getBoundingClientRect().top + window.scrollY + off) }, [s.scrollTo, s.offset || 0])
    await pg.waitForTimeout(700)
    await pg.screenshot({ path: `${out}/${s.name}.png` })
    console.log("captured", s.name)
    await ctx.close()
  }
  await b.close()
})()
