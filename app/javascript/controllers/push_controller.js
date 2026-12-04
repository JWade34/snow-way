import { Controller } from "@hotwired/stimulus"

// Powder alerts as phone notifications (Web Push). Works in Chrome, Edge, Firefox and Android, in Safari on a Mac,
// and on iPhone once SnowWay is on the Home Screen (iOS 16.4+). iPhone visitors in Safari get the install steps instead.
// Inside the SnowWay phone apps it uses native notifications instead (Capacitor PushNotifications): Apple push on
// iPhone, Firebase Cloud Messaging on Android. The layout's native-push meta says the server can send to this app.
// One device can follow several resorts; each alert is remembered in localStorage so the button shows "on".
export default class extends Controller {
  static targets = ["offer", "on", "blocked", "ios", "error", "button", "deals", "weekly", "weeklyNote", "settings"]
  static values = { resortId: String, placement: String, crewToken: String }

  connect() {
    this.refresh()
    this.onChange = () => this.refresh() // another push button on this page turned alerts on or off
    window.addEventListener("snowway:push-changed", this.onChange)
  }

  disconnect() { window.removeEventListener("snowway:push-changed", this.onChange) }

  get key() { return this.crewTokenValue ? `snowway_push:crew:${this.crewTokenValue}` : `snowway_push:${this.resortIdValue || "all"}` }
  get vapid() { return document.querySelector('meta[name="vapid-public-key"]')?.content }
  get native() { return window.Capacitor?.isNativePlatform?.() ? window.Capacitor.Plugins.PushNotifications : null }
  get nativePush() { return !!document.querySelector('meta[name="native-push"]') }
  get platform() { return window.Capacitor?.getPlatform?.() === "android" ? "android" : "ios" }
  get supported() {
    if (this.native) return this.nativePush
    return "serviceWorker" in navigator && "PushManager" in window && "Notification" in window && !!this.vapid
  }
  get standalone() { return !!window.snowwayApp?.standalone?.() }
  get ios() {
    const ua = navigator.userAgent
    return /iPhone|iPad|iPod/.test(ua) || (ua.includes("Macintosh") && navigator.maxTouchPoints > 1)
  }

  capture(event, props = {}) {
    window.posthog?.capture?.(event, { page: window.location.pathname, placement: this.placementValue, resort_id: this.resortIdValue || null, standalone: this.standalone, ...props })
  }

  async subscription() {
    const reg = await navigator.serviceWorker.getRegistration()
    return reg ? reg.pushManager.getSubscription() : null
  }

  async refresh() {
    let state = "none"
    if (this.native && this.supported) {
      const { receive } = await this.native.checkPermissions().catch(() => ({ receive: "prompt" }))
      state = receive === "denied" ? "blocked" : (receive === "granted" && localStorage.getItem(this.key) ? "on" : "offer")
    } else if (this.native) {
      state = "none"
    } else if (!this.supported) {
      state = this.ios && !this.standalone && this.vapid ? "ios" : "none"
    } else if (Notification.permission === "denied") {
      state = "blocked"
    } else {
      const sub = await this.subscription().catch(() => null)
      if (!sub) localStorage.removeItem(this.key)
      state = sub && localStorage.getItem(this.key) && Notification.permission === "granted" ? "on" : "offer"
    }
    this.show(state)
    this.dealsTargets.forEach((box) => { box.checked = localStorage.getItem("snowway_push_deals") === "1" })
    this.weeklyTargets.forEach((box) => { box.checked = localStorage.getItem("snowway_push_weekly") === "1" })
    this.weeklyNoteTargets.forEach((p) => p.classList.toggle("hidden", localStorage.getItem("snowway_push_weekly") !== "1"))
  }

  // The push address this device registered with (APNs or Firebase token in the apps, Web Push endpoint elsewhere).
  // The apps keep it under snowway_apns_token on both platforms (the name predates Android).
  async endpoint() {
    if (this.native) return localStorage.getItem("snowway_apns_token")
    return (await this.subscription().catch(() => null))?.endpoint
  }

  // What this device gets besides powder alerts (data-setting "weekly" or "deals"). The Thursday Powder Report starts
  // on with a device's first alert. Gear sales are their own opt-in and start off.
  async toggle(event) {
    const box = event.target
    const setting = box.dataset.setting
    const on = box.checked
    const endpoint = await this.endpoint()
    if (!endpoint) { box.checked = !on; return }
    window.snowwayApp?.haptic?.("selection")
    const res = await fetch("/push_subscriptions/settings", { method: "PATCH", headers: this.headers(), body: JSON.stringify({ endpoint, [setting]: on }) }).catch(() => null)
    if (!res?.ok) { box.checked = !on; return }
    this.remember(setting, on)
    this.capture(`push_${setting}_${on ? "on" : "off"}`)
  }

  remember(setting, on) { on ? localStorage.setItem(`snowway_push_${setting}`, "1") : localStorage.removeItem(`snowway_push_${setting}`) }

  // The server answers a save with what the device now gets.
  remembered(res) {
    return res.json().then((d) => { this.remember("weekly", !!d?.weekly); this.remember("deals", !!d?.deals) }).catch(() => {})
  }

  show(state) {
    const map = { offer: this.offerTargets, on: this.onTargets, blocked: this.blockedTargets, ios: this.iosTargets }
    Object.entries(map).forEach(([name, els]) => els.forEach((el) => el.classList.toggle("hidden", name !== state)))
    this.element.classList.toggle("hidden", state === "none")
    // iPhone app: Apple only shows its prompt once, so after a "Don't Allow" the way back is the Settings app.
    this.settingsTargets.forEach((b) => b.classList.toggle("hidden", !(state === "blocked" && this.native && this.platform === "ios")))
    this.element.closest("#alert-form")?.setAttribute("data-push-state", state) // app CSS: notifications before email
  }

  busy(on) { this.buttonTargets.forEach((b) => { b.disabled = on; b.classList.toggle("opacity-60", on) }) }

  get threshold() {
    const select = this.element.closest("section")?.querySelector("select[name='subscriber[threshold_inches]']")
    return select?.value || "6"
  }

  headers() {
    return { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "" }
  }

  // Asks the phone for permission (Android 13+ shows its own prompt too), registers with APNs or Firebase,
  // and returns the device token.
  async nativeToken() {
    const { receive } = await this.native.requestPermissions()
    this.capture("push_permission", { outcome: receive })
    if (receive !== "granted") return null
    // The token arrives as a "registration" event. The iPhone app also keeps it natively (SnowWay.apnsToken), which
    // we poll as a backup in case the event is missed (Android has no SnowWay plugin, so the poll finds nothing). Settle first, then clean up, so cleanup can never hang the button.
    return new Promise((resolve, reject) => {
      let settled = false
      const handles = []
      const timers = []
      const done = (fn, value) => {
        if (settled) return
        settled = true
        timers.forEach(clearTimeout)
        fn(value)
        handles.forEach((h) => Promise.resolve(h).then((x) => x?.remove?.()).catch(() => {}))
      }
      handles.push(this.native.addListener("registration", (t) => done(resolve, t?.value)))
      handles.push(this.native.addListener("registrationError", (e) => done(reject, new Error(e?.error || "registration failed"))))
      Promise.resolve(this.native.register()).catch((e) => done(reject, e))
      const poll = async (n) => {
        const token = (await window.snowwayApp?.native?.("apnsToken"))?.token
        if (token) return done(resolve, token)
        if (n > 0) timers.push(setTimeout(() => poll(n - 1), 1000))
      }
      timers.push(setTimeout(() => poll(12), 1500))
      timers.push(setTimeout(() => done(reject, new Error("registration timed out")), 15000))
    })
  }

  save(body) {
    return fetch("/push_subscriptions", {
      method: "POST", headers: this.headers(),
      body: JSON.stringify({ resort_id: this.resortIdValue, crew_token: this.crewTokenValue || undefined, threshold_inches: this.threshold, page_path: window.location.pathname, standalone: this.standalone, ...body })
    }).then((res) => { if (!res.ok) throw new Error(`save failed ${res.status}`); return this.remembered(res) })
  }

  async enable() {
    this.capture("push_prompt_click")
    this.errorTargets.forEach((el) => el.classList.add("hidden"))
    this.busy(true)
    try {
      if (this.native) {
        const token = await this.nativeToken()
        if (!token) return
        await this.save({ platform: this.platform, subscription: { endpoint: token } })
        localStorage.setItem("snowway_apns_token", token)
        localStorage.setItem(this.key, "1")
        window.snowwayApp?.haptic?.("success")
        window.snowwayApp?.native?.("requestReview")
        this.capture("push_subscribed", { threshold_inches: this.threshold, platform: this.platform })
        return
      }
      const permission = await Notification.requestPermission() // first, so Safari sees the tap
      this.capture("push_permission", { outcome: permission })
      if (permission !== "granted") return
      const reg = await navigator.serviceWorker.ready
      const sub = (await reg.pushManager.getSubscription()) ||
        (await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: this.keyBytes(this.vapid) }))
      await this.save({ subscription: sub.toJSON() })
      localStorage.setItem(this.key, "1")
      this.capture("push_subscribed", { threshold_inches: this.threshold })
    } catch (e) {
      window.snowwayApp?.haptic?.("error")
      this.capture("push_error", { message: String(e?.message || e).slice(0, 120) })
      this.errorTargets.forEach((el) => el.classList.remove("hidden"))
    } finally {
      this.busy(false)
      this.refresh()
      window.dispatchEvent(new CustomEvent("snowway:push-changed"))
    }
  }

  // Opens SnowWay's page in the iPhone Settings app (the app-settings: link, handed to iOS by the app's web view).
  openSettings() {
    this.capture("push_open_settings")
    window.location.href = "app-settings:"
  }

  async disable() {
    this.busy(true)
    try {
      const token = this.native && localStorage.getItem("snowway_apns_token")
      const sub = this.native ? null : await this.subscription()
      if (token) {
        await fetch("/push_subscriptions", { method: "DELETE", headers: this.headers(), body: JSON.stringify({ endpoint: token, resort_id: this.resortIdValue, crew_token: this.crewTokenValue || undefined }) })
      } else if (sub) {
        const res = await fetch("/push_subscriptions", { method: "DELETE", headers: this.headers(), body: JSON.stringify({ endpoint: sub.endpoint, resort_id: this.resortIdValue, crew_token: this.crewTokenValue || undefined }) })
        const { remaining } = res.ok ? await res.json() : { remaining: 1 }
        if (remaining === 0) await sub.unsubscribe()
      }
      localStorage.removeItem(this.key)
      this.capture("push_unsubscribed")
    } finally {
      this.busy(false)
      this.refresh()
      window.dispatchEvent(new CustomEvent("snowway:push-changed"))
    }
  }

  keyBytes(base64url) {
    const padded = (base64url + "=".repeat((4 - (base64url.length % 4)) % 4)).replace(/-/g, "+").replace(/_/g, "/")
    return Uint8Array.from(atob(padded), (c) => c.charCodeAt(0))
  }
}
