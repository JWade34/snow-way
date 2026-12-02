// Records clicks on affiliate links (rel="sponsored") so the admin can show which pages earn.
// Sends page path, link URL, and link text only. No cookies or personal data.
document.addEventListener("click", (event) => {
  const link = event.target.closest && event.target.closest('a[rel~="sponsored"]')
  if (!link) return
  const data = new FormData()
  data.append("page", window.location.pathname)
  data.append("href", link.href)
  data.append("label", (link.textContent || "").trim().slice(0, 120))
  if (navigator.sendBeacon) navigator.sendBeacon("/t/a", data)
  if (window.posthog && window.posthog.capture) {
    const box = link.closest("[data-placement]")
    window.posthog.capture("affiliate_click", { page: window.location.pathname, href: link.href, label: data.get("label"), placement: box ? box.dataset.placement : "inline" })
  }
}, { capture: true })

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
  if (!(window.posthog && window.posthog.capture)) return
  const magnet = form.querySelector('[name="subscriber[magnet]"]')
  const resort = form.querySelector('[name="subscriber[resort_id]"]')
  window.posthog.capture("email_signup", {
    page: window.location.pathname,
    form: (magnet && magnet.value) || (resort && resort.value ? "resort_alert" : "storm_alert"),
    placement: (form.closest("[data-placement]") || {}).dataset?.placement || "other"
  })
}, { capture: true })
