// Builds the Google Play feature graphic (1024x500) with the SnowWay wordmark, icon and tagline.
//   node script/store_shots/feature_graphic.cjs docs/store-assets/play-feature-graphic.png
const fs = require("fs")
const { chromium } = require(process.cwd() + "/tmp/ux-tools/node_modules/playwright")
const out = process.argv[2] || "docs/store-assets/play-feature-graphic.png"

const dataUri = (file, type) => `data:${type};base64,${fs.readFileSync(file).toString("base64")}`
const font = dataUri("app/assets/fonts/plus-jakarta-sans-latin.woff2", "font/woff2")
const icon = dataUri("public/icon.png", "image/png")

// Fixed snowflake positions so the image is the same every run.
const flakes = [[60, 40, 3], [180, 420, 2], [320, 70, 2], [470, 450, 3], [610, 30, 2], [760, 400, 2], [880, 90, 3],
  [960, 330, 2], [540, 120, 2], [140, 260, 2], [990, 470, 2], [410, 300, 2], [700, 210, 2], [250, 160, 2]]
  .map(([x, y, s]) => `<span style="left:${x}px;top:${y}px;width:${s}px;height:${s}px;opacity:${s === 3 ? 0.7 : 0.45}"></span>`).join("")

const html = `<!DOCTYPE html><html><head><style>
@font-face { font-family: Jakarta; src: url(${font}) format("woff2"); font-weight: 200 800; }
* { box-sizing: border-box; margin: 0; padding: 0; }
body { width: 1024px; height: 500px; overflow: hidden; font-family: Jakarta, sans-serif; color: #fff;
  background: radial-gradient(120% 90% at 30% 0%, #12385a 0%, #0b1a33 50%, #070f1f 100%); position: relative; }
.flakes span { position: absolute; border-radius: 50%; background: #fff; }
.wrap { position: absolute; inset: 0; display: flex; align-items: center; gap: 56px; padding: 0 72px; }
.icon { width: 220px; height: 220px; border-radius: 48px; flex: none;
  box-shadow: 0 24px 60px rgba(0,0,0,.55), 0 0 90px rgba(34,211,238,.25); }
.mark { font-size: 84px; font-weight: 800; letter-spacing: -.02em; line-height: 1; }
.mark b { font-weight: 800; color: #22d3ee; }
.tag { margin-top: 18px; font-size: 34px; font-weight: 700; line-height: 1.15; }
.tag em { font-style: normal; color: #67e8f9; }
.sub { margin-top: 14px; font-size: 21px; font-weight: 500; color: #cbd5e1; line-height: 1.35; }
</style></head><body>
<div class="flakes">${flakes}</div>
<div class="wrap">
  <img class="icon" src="${icon}" alt="">
  <div>
    <div class="mark">SNOW<b>WAY</b></div>
    <div class="tag">Know where the <em>powder</em> is</div>
    <div class="sub">214 ski resorts ranked by the next 7 days of snow</div>
  </div>
</div>
</body></html>`

;(async () => {
  const browser = await chromium.launch()
  const page = await browser.newPage({ viewport: { width: 1024, height: 500 } })
  await page.setContent(html)
  await page.evaluate(() => document.fonts.ready)
  await page.screenshot({ path: out })
  await browser.close()
  console.log(`Wrote ${out}`)
})()
