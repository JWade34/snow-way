import { Controller } from "@hotwired/stimulus"

// First launch of the iPhone app: thank-you, pass picker, then a soft ask for powder alerts. Shown once.
const SEEN = "snowway_welcomed"

export default class extends Controller {
  static targets = ["step", "push"]

  connect() {
    if (localStorage.getItem(SEEN)) { this.element.remove(); return }
    this.element.classList.remove("hidden")
    document.documentElement.classList.add("overflow-hidden")
    this.onPush = () => { if (localStorage.getItem("snowway_push:all")) this.finish() }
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
    const push = this.pushTarget.querySelector("[data-controller=push]")
    const offered = push && !push.classList.contains("hidden") && !push.querySelector("[data-push-target=offer]")?.classList.contains("hidden")
    offered ? this.show("alerts") : this.finish()
  }

  finish() {
    localStorage.setItem(SEEN, "1")
    this.show("done")
    window.snowwayApp?.haptic?.("success")
    setTimeout(() => {
      this.element.classList.add("transition-opacity", "duration-500", "opacity-0")
      setTimeout(() => this.element.remove(), 500)
      document.documentElement.classList.remove("overflow-hidden")
    }, 1100)
  }
}
