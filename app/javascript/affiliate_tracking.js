// Records clicks on affiliate links (rel="sponsored") so the admin can show which pages earn.
// Sends page path, link URL, and link text only. No cookies or personal data.
document.addEventListener("click", (event) => {
  const link = event.target.closest && event.target.closest('a[rel~="sponsored"]')
  if (!link) return
  const data = new FormData()
  data.append("page", window.location.pathname)
  data.append("href", link.href)
  data.append("label", (link.textContent || "").trim().slice(0, 120))
  const box = link.closest("[data-placement]")
  const placement = box ? box.dataset.placement : "inline"
  data.append("placement", placement)
  if (navigator.sendBeacon) navigator.sendBeacon("/t/a", data)
  if (window.posthog && window.posthog.capture) {
    window.posthog.capture("affiliate_click", { page: window.location.pathname, href: link.href, label: data.get("label"), placement })
  }
}, { capture: true })

// Clicks through to a partner forecaster's site, so we can tell each partner how many readers we sent them.
document.addEventListener("click", (event) => {
  const link = event.target.closest && event.target.closest("a[data-forecaster]")
  if (!link) return
  window.posthog?.capture?.("forecaster_click", { page: window.location.pathname, forecaster: link.dataset.forecaster, href: link.href })
  window.snowwayTally?.("forecaster", link.dataset.forecaster)
}, { capture: true })

// Counts for the Monday scoreboard (our own database, counts only). Used by the share buttons too.
window.snowwayTally = (kind, key) => {
  if (!navigator.sendBeacon) return
  const data = new FormData()
  data.append("kind", kind)
  data.append("key", key)
  navigator.sendBeacon("/t/tally", data)
}

// Website taps on App Store links: the first step of the path into the app (admin Growth tab). Not counted inside the apps.
document.addEventListener("click", (event) => {
  const link = event.target.closest && event.target.closest('a[href*="apps.apple.com"]')
  if (!link || window.Capacitor?.isNativePlatform?.() || !navigator.sendBeacon) return
  const data = new FormData()
  data.append("page", window.location.pathname)
  navigator.sendBeacon("/t/app", data)
}, { capture: true })

// Where this browser first came from, saved once on its first visit (outside referrer, UTM tags, landing page).
// It stays on the device and is only sent with a signup form, so each subscriber shows where they came from.
const FIRST_TOUCH = "snowway_first_touch"
const saveFirstTouch = () => {
  try {
    if (localStorage.getItem(FIRST_TOUCH)) return
    const q = new URLSearchParams(window.location.search)
    let ref = ""
    try { const r = new URL(document.referrer); if (r.hostname !== window.location.hostname && !r.hostname.endsWith("snowway.app")) ref = r.hostname } catch (e) {}
    localStorage.setItem(FIRST_TOUCH, JSON.stringify({ ref, utm_source: q.get("utm_source") || "", utm_medium: q.get("utm_medium") || "",
      utm_campaign: q.get("utm_campaign") || "", landing: window.location.pathname }))
  } catch (e) {}
}
saveFirstTouch()

// Records email signups in PostHog (which page and which form), never the email address itself,
// so we can see which pages and offers turn visitors into subscribers.
document.addEventListener("submit", (event) => {
  const form = event.target
  if (!form || !form.action || !/\/subscribers/.test(form.action)) return
  // Bot guard: copy the page's signup key into the form (scripts posting directly never have it).
  const meta = document.querySelector('meta[name="signup-key"]')
  if (meta && !form.querySelector('[name="subscriber[key]"]')) {
    const input = document.createElement("input")
    input.type = "hidden"
    input.name = "subscriber[key]"
    input.value = meta.content
    form.appendChild(input)
  }
  try {
    const touch = JSON.parse(localStorage.getItem(FIRST_TOUCH) || "{}")
    touch.standalone = window.snowwayApp?.standalone?.() ? "1" : "" // installed to the home screen (the apps are detected on the server)
    for (const [ k, v ] of Object.entries(touch)) {
      if (!v || form.querySelector(`[name="subscriber[first_touch][${k}]"]`)) continue
      const input = document.createElement("input")
      input.type = "hidden"
      input.name = `subscriber[first_touch][${k}]`
      input.value = String(v).slice(0, 255)
      form.appendChild(input)
    }
  } catch (e) {}
  if (!(window.posthog && window.posthog.capture)) return
  const magnet = form.querySelector('[name="subscriber[magnet]"]')
  const resort = form.querySelector('[name="subscriber[resort_id]"]')
  window.posthog.capture("email_signup", {
    page: window.location.pathname,
    form: (magnet && magnet.value) || (resort && resort.value ? "resort_alert" : "storm_alert"),
    placement: (form.closest("[data-placement]") || {}).dataset?.placement || "other"
  })
}, { capture: true })
