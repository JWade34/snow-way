import { Controller } from "@hotwired/stimulus"

// First launch of the phone apps: thank-you, pass picker, then soft asks for powder alerts and location. Shown once.
// Location is saved the same way the Near me page saves it (nearby_controller.js), so that page opens sorted.
const SEEN = "snowway_welcomed"
const NEAR = "snowway_near_me"

export default class extends Controller {
  static targets = ["step", "push", "locate"]

  connect() {
    if (localStorage.getItem(SEEN)) { this.element.remove(); return }
    this.element.classList.remove("hidden")
    document.documentElement.classList.add("overflow-hidden")
    this.onPush = () => { if (localStorage.getItem("snowway_push:all")) this.afterAlerts() }
    window.addEventListener("snowway:push-changed", this.onPush)
    window.posthog?.capture?.("welcome_shown")
  }

  disconnect() {
    window.removeEventListener("snowway:push-changed", this.onPush)
    document.documentElement.classList.remove("overflow-hidden")
  }

  show(name) {
    this.stepTargets.forEach((s) => s.classList.toggle("hidden", s.dataset.step !== name))
    window.posthog?.capture?.("welcome_step", { step: name })
  }

  next() { this.show("pass") }

  pass(event) {
    const pass = event.currentTarget.dataset.pass
    localStorage.setItem("snowway_pass", pass)
    window.snowwayApp?.native?.("setPass", { pass })
    window.posthog?.capture?.("pass_picked", { pass, placement: "welcome" })
    window.dispatchEvent(new CustomEvent("snowway:pass-changed", { detail: pass }))
    // Skip the alerts step if notifications aren't available or are already on.
    const push = this.hasPushTarget && this.pushTarget.querySelector("[data-controller=push]")
    const offered = push && !push.classList.contains("hidden") && !push.querySelector("[data-push-target=offer]")?.classList.contains("hidden")
    offered ? this.show("alerts") : this.afterAlerts()
  }

  afterAlerts() {
    if (this.alertsDone) return
    this.alertsDone = true
    navigator.geolocation ? this.show("location") : this.finish()
  }

  // Asks the phone for location once. Yes: the Near me page opens sorted by distance. No: carry on.
  locate() {
    this.locateTarget.disabled = true
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const lat = Math.round(pos.coords.latitude * 100) / 100, lon = Math.round(pos.coords.longitude * 100) / 100
        try { localStorage.setItem(NEAR, JSON.stringify({ lat, lon, at: Date.now() })) } catch (e) {}
        window.posthog?.capture?.("welcome_location", { outcome: "granted" })
        this.finish("/ski-resorts-near-me")
      },
      () => { window.posthog?.capture?.("welcome_location", { outcome: "denied" }); this.finish() },
      { timeout: 15000, maximumAge: 600000 }
    )
  }

  finish(next) {
    if (this.finished) return
    this.finished = true
    localStorage.setItem(SEEN, "1")
    this.show("done")
    window.snowwayApp?.haptic?.("success")
    setTimeout(() => {
      if (typeof next === "string") { window.Turbo ? window.Turbo.visit(next) : (window.location.href = next) }
      this.element.classList.add("transition-opacity", "duration-500", "opacity-0")
      setTimeout(() => this.element.remove(), 500)
      document.documentElement.classList.remove("overflow-hidden")
    }, 1100)
  }
}
