// In-App Event art for the App Store: a powder night over layered peaks, flat colors (Apple: no text, logos,
// borders or gradients in event media). Card 16:9 (3840x2160) and detail 9:16 (2160x3840).
//   node script/store_shots/event_art.cjs docs/store-assets/app/events            (Christmas, seed 7)
//   node script/store_shots/event_art.cjs docs/store-assets/app/events mlk 23 dawn  (MLK: other peaks, dawn sky)
const fs = require("fs")
const path = require("path")
const { chromium } = require(process.cwd() + "/tmp/ux-tools/node_modules/playwright")
const out = process.argv[2] || "docs/store-assets/app/events"
const prefix = process.argv[3] ? `${process.argv[3]}-` : ""
const sky = process.argv[5] === "dawn" ? { bg: "#13203d", moon: "#fde68a" } : { bg: "#0b1324", moon: "#e0f2fe" }
fs.mkdirSync(out, { recursive: true })

// Deterministic random so reruns make the same picture.
let seed = Number(process.argv[4] || 7)
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647)

function scene(w, h) {
  // A ridge of real peaks: alternating valleys and summits, each summit with a snow cap that follows its slopes.
  const ridge = (base, amp, count, color, cap) => {
    const step = w / count
    const pts = []
    for (let i = -1; i <= count + 1; i++) {
      pts.push([ i * step + (rnd() - 0.5) * step * 0.3, base + amp * (0.15 + rnd() * 0.25) ])                 // valley
      pts.push([ (i + 0.5) * step + (rnd() - 0.5) * step * 0.4, base - amp * (0.45 + rnd() * 0.55) ])          // summit
    }
    const d = `M0,${h} L` + pts.map((p) => p.map(Math.round).join(",")).join(" L") + ` L${w},${h} Z`
    let caps = ""
    if (cap) for (let i = 1; i < pts.length - 1; i += 2) {
      const [l, t, r] = [ pts[i - 1], pts[i], pts[i + 1] ]
      const f = 0.28 + rnd() * 0.12 // how far down the slope the snow reaches
      const at = (a, k) => [ t[0] + (a[0] - t[0]) * k, t[1] + (a[1] - t[1]) * k ]
      const L = at(l, f), R = at(r, f), M1 = at(l, f * 0.55), M2 = at(r, f * 0.6)
      const dip = (p, q, k) => [ (p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + (t[1] - base) * -k ]
      const poly = [ t, R, dip(R, M2, 0.05), M2, dip(M2, M1, 0.08), M1, dip(M1, L, 0.04), L ]
      caps += `<path d="M${poly.map((p) => p.map(Math.round).join(",")).join(" L")} Z" fill="#e2e8f0"/>`
    }
    return `<path d="${d}" fill="${color}"/>${caps}`
  }
  const flakes = Array.from({ length: Math.round(w * h / 9000) }, () => {
    const r = (rnd() ** 3) * (w / 380) + w / 1500
    return `<circle cx="${(rnd() * w).toFixed(0)}" cy="${(rnd() * h).toFixed(0)}" r="${r.toFixed(1)}" fill="#ffffff" opacity="${(0.35 + rnd() * 0.6).toFixed(2)}"/>`
  }).join("")
  const u = Math.min(w, h)
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">
    <rect width="${w}" height="${h}" fill="${sky.bg}"/>
    <circle cx="${w * 0.78}" cy="${h * 0.2}" r="${u * 0.07}" fill="${sky.moon}" opacity="0.9"/>
    ${ridge(h * 0.56, Math.min(w, h) * 0.32, w > h ? 4 : 2, "#1e3a5f", true)}
    ${ridge(h * 0.7, Math.min(w, h) * 0.22, w > h ? 6 : 3, "#164e63", true)}
    ${ridge(h * 0.84, Math.min(w, h) * 0.12, w > h ? 9 : 5, "#0e7490", false)}
    ${ridge(h * 0.95, Math.min(w, h) * 0.05, w > h ? 12 : 6, "#e2e8f0", false)}
    ${flakes}
  </svg>`
}

;(async () => {
  const browser = await chromium.launch()
  for (const [name, w, h] of [ [ "event-card", 3840, 2160 ], [ "event-detail", 2160, 3840 ] ]) {
    const page = await browser.newPage({ viewport: { width: w / 2, height: h / 2 }, deviceScaleFactor: 2 })
    await page.setContent(`<html><body style="margin:0">${scene(w / 2, h / 2)}</body></html>`)
    await page.screenshot({ path: path.join(out, `${prefix}${name}.png`) })
    await page.close()
  }
  await browser.close()
  console.log("done", out)
})()
