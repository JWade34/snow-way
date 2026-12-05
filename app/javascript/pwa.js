// Makes snowway.app installable as an app. Registers the service worker, keeps the browser's install prompt
// for the "Get the app" buttons, and tells PostHog when the site is opened as an installed app.
// Inside the SnowWay iPhone app (Capacitor shell), the site counts as installed too.
const nativeApp = () => !!window.Capacitor?.isNativePlatform?.()
const standalone = () => nativeApp() || window.matchMedia("(display-mode: standalone)").matches || window.navigator.standalone === true
const capture = (event, props = {}) => window.posthog?.capture?.(event, { page: window.location.pathname, ...props })

window.snowwayApp = { prompt: null, standalone, nativeApp }

// The phone apps skip the service worker: Android's WebView sends service-worker page loads without the app's
// user agent, so the server would serve the website layout. The apps have their own offline screen.
if ("serviceWorker" in navigator) {
  if (nativeApp()) {
    navigator.serviceWorker.getRegistrations().then((regs) => regs.forEach((r) => r.unregister())).catch(() => {})
  } else {
    window.addEventListener("load", () => navigator.serviceWorker.register("/service-worker.js", { scope: "/" }).catch(() => {}))
  }
}

window.addEventListener("beforeinstallprompt", (event) => {
  event.preventDefault()
  window.snowwayApp.prompt = event
  document.dispatchEvent(new CustomEvent("snowway:installable"))
})

window.addEventListener("appinstalled", () => {
  window.snowwayApp.prompt = null
  capture("app_installed")
  document.dispatchEvent(new CustomEvent("snowway:installed"))
})

// Android app: its web view has no Web Share, so every Share button uses the app's native share sheet instead.
if (!navigator.share && window.Capacitor?.PluginHeaders?.find((h) => h.name === "SnowWay")?.methods?.some((m) => m.name === "shareText")) {
  navigator.share = ({ text, url } = {}) => window.Capacitor.Plugins.SnowWay.shareText({ text: [ text, url ].filter(Boolean).join(" ") })
}

// iPhone app only: native features through Capacitor (Haptics plugin and the app's own SnowWay plugin).
// Both helpers do nothing on the website.
const plugins = () => (nativeApp() ? window.Capacitor.Plugins : {})
window.snowwayApp.native = (method, args = {}) => plugins().SnowWay?.[method]?.(args)?.catch?.(() => {})
window.snowwayApp.haptic = (kind = "light") => {
  const h = plugins().Haptics
  if (!h) return
  if (kind === "success" || kind === "error" || kind === "warning") return h.notification({ type: kind.toUpperCase() }).catch(() => {})
  if (kind === "selection") return h.selectionChanged().catch(() => {})
  h.impact({ style: kind === "medium" ? "MEDIUM" : "LIGHT" }).catch(() => {})
}

if (nativeApp() && !window.snowwayApp.listening) {
  window.snowwayApp.listening = true
  const { PushNotifications } = window.Capacitor.Plugins
  // A tapped notification opens its page. "Places to stay" on a powder alert opens the lodging page instead.
  PushNotifications?.addListener("pushNotificationActionPerformed", (action) => {
    const data = action?.notification?.data || {}
    const url = action.actionId === "stay" && data.stay_url ? data.stay_url : data.url
    capture("push_opened", { action: action.actionId, url })
    // Tapping a powder alert to read the forecast is a happy moment: ask for a rating after ~10 seconds on the
    // resort page (see visit below). The app still waits for the 3rd session and 4 months between asks.
    if (action.actionId !== "stay" && data.url?.includes("utm_campaign=powder_alert")) sessionStorage.setItem("snowway.reviewAfterAlert", "1")
    if (url && url.startsWith("/")) window.location.href = url
  })
  // Light taps on buttons and toggles, the way native iPhone apps feel. Links stay silent.
  document.addEventListener("click", (e) => {
    if (e.target.closest?.("button, [data-haptic], summary")) window.snowwayApp.haptic(e.target.closest("[data-haptic]")?.dataset.haptic || "light")
  }, { passive: true })
  document.addEventListener("change", (e) => { if (e.target.matches?.("select, input[type=checkbox], input[type=radio]")) window.snowwayApp.haptic("selection") })
  // Email signup, starting a crew or joining one worked: a success tap, and a good moment to ask for an App Store
  // rating (the app waits for the 3rd session and Apple limits how often it shows).
  document.addEventListener("turbo:submit-end", (e) => {
    const action = e.target?.action || ""
    if (e.detail?.success && (action.includes("/subscribers") || /\/crew(\/[a-z0-9]{8}\/join)?$/.test(new URL(action, location.href).pathname))) {
      window.snowwayApp.haptic("success"); window.snowwayApp.native("requestReview")
    }
  })
  // Opening the app clears the red badge. Each resort page tells iOS about the visit, so Siri Suggestions and
  // Spotlight can offer that resort, and the home screen widget can default to it.
  const visit = () => {
    window.snowwayApp.native("clearBadge")
    const m = window.location.pathname.match(/^\/resorts\/([a-z0-9-]+)\/?$/)
    const name = document.querySelector("h1")?.firstChild?.textContent?.trim() // "Vail" (the subtitle is a child span)
    if (m && name) window.snowwayApp.native("viewedResort", { slug: m[1], name: name.slice(0, 60) })
    if (m && sessionStorage.getItem("snowway.reviewAfterAlert")) {
      sessionStorage.removeItem("snowway.reviewAfterAlert")
      const path = window.location.pathname
      setTimeout(() => {
        if (document.visibilityState === "visible" && window.location.pathname === path) window.snowwayApp.native("requestReview")
      }, 10000)
    }
  }
  document.addEventListener("turbo:load", visit)
  document.addEventListener("visibilitychange", () => { if (document.visibilityState === "visible") window.snowwayApp.native("clearBadge") })
}

// Tips: count taps. In the iPhone app, Apple allows outside payment links only on the US App Store,
// so the tip jar stays hidden unless the app's storefront is the US. The Android app has no storefront check, so
// the tip jar stays hidden there (Google Play requires its own billing for in-app tips).
document.addEventListener("click", (e) => {
  const tip = e.target.closest?.("a[data-tip]")
  if (tip) capture("tip_click", { option: tip.dataset.tip, placement: tip.dataset.placement })
  const tracked = e.target.closest?.("[data-capture]") // simple one-off events, e.g. a crew's "Who's in?" answer
  if (tracked) capture(tracked.dataset.capture, { value: tracked.value || tracked.dataset.value || null })
})
// iPhone app 1.0.2+: links to other sites open in an in-app browser sheet (with Done), so you never get dropped
// into Safari. App Store, Messages, phone and mail links still go to their own apps.
document.addEventListener("click", (e) => {
  const browser = window.Capacitor?.Plugins?.Browser
  if (!browser || !window.Capacitor?.PluginHeaders?.some((h) => h.name === "Browser")) return
  const a = e.target.closest?.("a[href]")
  if (!a || e.defaultPrevented || !/^https?:$/.test(a.protocol)) return
  if (a.dataset.tip) return // tips open Stripe in Safari, as the App Review notes say (US guideline 3.1.1(a))
  if (a.hostname === location.hostname || a.hostname.endsWith("snowway.app") || /(^|\.)apple\.com$/.test(a.hostname)) return
  e.preventDefault()
  browser.open({ url: a.href, presentationStyle: "popover" }).catch(() => { location.href = a.href })
})
if (nativeApp()) {
  // Stay in the app, always. Scripts (Stay22's affiliate script) open new windows, which the app hands to Safari.
  // A new window after a tap on a real link opens in the in-app browser sheet; after any other tap it's dropped.
  let lastTap = null
  window.addEventListener("pointerdown", (e) => { lastTap = e.target }, true)
  const openWindow = window.open.bind(window)
  window.open = (url, ...rest) => {
    const href = url ? new URL(String(url), location.href) : null
    if (!href || !/^https?:$/.test(href.protocol)) return openWindow(url, ...rest)
    if (href.hostname === location.hostname) { location.href = href.href; return null }
    if (!lastTap?.closest?.("a[href], [data-booking]")) return null
    const browser = window.Capacitor?.Plugins?.Browser
    if (browser) { browser.open({ url: href.href, presentationStyle: "popover" }).catch(() => {}); return null }
    return openWindow(url, ...rest)
  }
  // Tab bar, the iPhone way: tapping the tab you're on scrolls to the top; switching tabs returns you to where
  // you were on that tab. A thin cyan bar shows a page is loading (on slow mountain signal).
  window.Turbo?.setProgressBarDelay?.(150)
  const spots = JSON.parse(sessionStorage.getItem("snowway_tab_spots") || "{}")
  // Called by the layout's click guard (which keeps Stay22 from ever seeing a tab tap), so this owns the navigation.
  window.snowwayTab = (e, tab) => {
    capture("tab_tap", { tab: tab.dataset.tab, from: window.location.pathname })
    const to = new URL(tab.href).pathname
    e.preventDefault()
    if (to === location.pathname) { window.scrollTo({ top: 0, behavior: "smooth" }); return }
    spots[location.pathname] = window.scrollY
    sessionStorage.setItem("snowway_tab_spots", JSON.stringify(spots))
    sessionStorage.setItem("snowway_tab_return", to)
    window.Turbo ? window.Turbo.visit(tab.href) : (location.href = tab.href)
  }
  document.addEventListener("turbo:load", () => {
    const back = sessionStorage.getItem("snowway_tab_return") === location.pathname && spots[location.pathname]
    sessionStorage.removeItem("snowway_tab_return")
    if (back) requestAnimationFrame(() => window.scrollTo(0, back))
  })
  // Full page loads: show the same thin bar while the next page comes in.
  window.addEventListener("beforeunload", () => {
    if (document.getElementById("app-loading")) return
    const bar = document.createElement("div")
    bar.id = "app-loading"
    document.body.append(bar)
  })
  window.addEventListener("pageshow", () => document.getElementById("app-loading")?.remove()) // back-swipe from cache
  document.documentElement.classList.add("native-app") // CSS hides [data-tip-jar] until .tips-ok
  Promise.resolve(window.snowwayApp.native("storefront")).then((r) => {
    window.snowwayApp.storefront = r?.countryCode || null
    document.documentElement.classList.toggle("tips-ok", r?.countryCode === "USA")
  })
}

// Inside the apps (a personal phone), remember the email someone signed up with, so the next resort's email alert
// is one tap. It stays on the phone; they still choose each signup by tapping the button.
if (standalone()) {
  const KEY = "snowway_email"
  document.addEventListener("turbo:submit-end", (e) => {
    const email = e.target?.querySelector?.("input[name='subscriber[email]']")?.value?.trim()
    if (e.detail?.success && email) localStorage.setItem(KEY, email)
  })
  const fill = () => {
    const email = localStorage.getItem(KEY)
    if (email) document.querySelectorAll("input[name='subscriber[email]']").forEach((i) => { if (!i.value) i.value = email })
  }
  document.addEventListener("turbo:load", fill)
  document.addEventListener("turbo:frame-load", fill)
}

if (standalone()) {
  window.posthog?.register?.({ app_mode: nativeApp() ? `${window.Capacitor.getPlatform?.() || "ios"}_app` : "standalone" })
  if (!sessionStorage.getItem("snowway_app_open")) {
    sessionStorage.setItem("snowway_app_open", "1")
    capture("app_open")
  }
}

// Native tab bar builds (2.0): resort forecast links open the native resort screen instead of the web page.
// Plain /resorts/<slug> only; sub-pages (where to stay, weather, lift tickets) and #sections stay on the web.
document.addEventListener("click", (event) => {
  if (!document.documentElement.classList.contains("native-tabs")) return
  const link = event.target.closest && event.target.closest("a[href]")
  if (!link || link.target === "_blank" || event.metaKey || event.ctrlKey) return
  let url
  try { url = new URL(link.href, window.location.href) } catch (e) { return }
  if (url.origin !== window.location.origin || url.hash || !/^\/resorts\/[a-z0-9-]+\/?$/.test(url.pathname)) return
  event.preventDefault()
  window.snowwayApp?.haptic?.("light")
  window.snowwayApp?.native?.("openNative", { path: url.pathname.replace(/\/$/, "") })
}, true)
