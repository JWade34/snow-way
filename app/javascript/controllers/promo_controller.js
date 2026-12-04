import { Controller } from "@hotwired/stimulus"

// Site-wide Powder Calendar bar. Stays out of the way: appears after the visitor has read a third of the page or
// spent 20 seconds, never on top of a signup form that's on screen, never for someone who already signed up on
// this device, and stays away for 30 days once dismissed or tapped.
const SNOOZE_DAYS = 30
const SIGNED_UP = "snowway_signed_up"

export default class extends Controller {
  static values = { key: String }

  connect() {
    if (this.snoozed() || this.signedUp()) return
    this.onScroll = () => {
      const max = document.documentElement.scrollHeight - window.innerHeight
      if (max <= 0 || window.scrollY / max > 0.33) this.show()
    }
    window.addEventListener("scroll", this.onScroll, { passive: true })
    this.timer = setTimeout(() => this.show(), 20000)
    // Hide while a signup form is on screen, so the bar never covers the form it's pointing to.
    this.forms = [ ...document.querySelectorAll("form[action='/subscribers']") ]
    this.visibleForms = new Set()
    if (this.forms.length && "IntersectionObserver" in window) {
      this.observer = new IntersectionObserver((entries) => {
        entries.forEach((e) => (e.isIntersecting ? this.visibleForms.add(e.target) : this.visibleForms.delete(e.target)))
        this.sync()
      })
      this.forms.forEach((f) => this.observer.observe(f))
    }
  }

  disconnect() {
    this.cleanup()
    this.observer?.disconnect()
  }

  show() {
    this.cleanup()
    if (this.signedUp()) return
    this.ready = true
    this.sync()
    if (!this.element.hidden) this.capture("promo_bar_view")
  }

  sync() {
    if (!this.ready || this.closed) return
    this.element.hidden = this.visibleForms?.size > 0
  }

  cleanup() {
    if (this.onScroll) window.removeEventListener("scroll", this.onScroll)
    clearTimeout(this.timer)
  }

  // Close button: hide for 30 days.
  dismiss() {
    this.close("promo_bar_dismiss")
  }

  // "Get it": counts the tap, then snoozes the bar like a dismissal.
  click() {
    this.close("promo_bar_click")
  }

  close(event) {
    this.closed = true
    this.element.hidden = true
    this.capture(event)
    try { window.localStorage.setItem(this.keyValue, String(Date.now())) } catch (_) {}
  }

  snoozed() {
    let at = null
    try { at = window.localStorage.getItem(this.keyValue) } catch (_) {}
    if (!at) return false
    if (at === "1") return true // dismissed before the 30-day snooze existed
    return Date.now() - Number(at) < SNOOZE_DAYS * 86400000
  }

  signedUp() {
    try { return window.localStorage.getItem(SIGNED_UP) === "1" } catch (_) { return false }
  }

  capture(event) {
    window.posthog?.capture?.(event, { page: window.location.pathname })
  }
}

// Any successful email signup on this device turns the bar off for good.
if (!window.snowwayPromoListener) {
  window.snowwayPromoListener = true
  document.addEventListener("turbo:submit-end", (e) => {
    const action = e.target?.getAttribute?.("action") || ""
    if (e.detail?.success && action.startsWith("/subscribers")) {
      try { window.localStorage.setItem(SIGNED_UP, "1") } catch (_) {}
      document.querySelectorAll("[data-controller~='promo']").forEach((el) => { el.hidden = true })
    }
  })
}
