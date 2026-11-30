import { Controller } from "@hotwired/stimulus"

// The "Skiing with friends?" crew card. First-day visitors don't see it; from a later day it shows until they start
// a crew or hide it. The first-visit day is the one install_controller.js saves (snowway_first_day).
const OFF = "snowway_crew_nudge_off"

export default class extends Controller {
  connect() {
    try {
      if (localStorage.getItem(OFF)) return this.element.remove()
      const today = new Date().toISOString().slice(0, 10)
      const first = localStorage.getItem("snowway_first_day") || (localStorage.setItem("snowway_first_day", today), today)
      if (first === today) return
    } catch { return }
    this.element.classList.remove("hidden")
    window.posthog?.capture?.("crew_nudge_shown", { page: window.location.pathname })
  }

  start() {
    window.posthog?.capture?.("crew_nudge_click", { page: window.location.pathname })
  }

  dismiss() {
    try { localStorage.setItem(OFF, "1") } catch {}
    window.posthog?.capture?.("crew_nudge_dismiss", { page: window.location.pathname })
    this.element.remove()
  }
}
