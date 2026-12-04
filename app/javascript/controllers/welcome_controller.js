import { Controller } from "@hotwired/stimulus"

// First launch of the phone apps: thank-you, pass picker, soft asks for powder alerts and location, then "What are
// you here for?", which decides where they land (powder rankings, a new crew, or their home mountain). Shown once.
// Location is saved the same way the Near me page saves it (nearby_controller.js), so that page opens sorted.
const SEEN = "snowway_welcomed"
const NEAR = "snowway_near_me"

export default class extends Controller {
  static targets = ["step", "push", "locate", "homeForm", "homeInput", "passName", "sample", "sampleTitle", "sampleBody"]

  connect() {
    if (localStorage.getItem(SEEN)) { this.element.remove(); return }
    this.element.classList.remove("hidden")
    document.documentElement.classList.add("overflow-hidden")
    // Whatever they answer in the iPhone's prompt (allow or don't), move on to the next step.
    this.onPush = () => { if (this.stepTargets.find((s) => !s.classList.contains("hidden"))?.dataset.step === "alerts") this.afterAlerts() }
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
    if (offered) { this.preview(pass); this.show("alerts") } else this.afterAlerts()
  }

  // Fills the alerts step's example notification with this week's snowiest resort on their pass, so they see the
  // real thing before the iPhone's own prompt. Keeps the generic text if the forecast can't load.
  async preview(pass) {
    const names = { epic: "Epic", ikon: "Ikon", indy: "Indy", mountain_collective: "Mountain Collective" }
    if (names[pass] && this.hasPassNameTarget) this.passNameTarget.textContent = `a mountain on your ${names[pass]} pass`
    const query = names[pass] ? `&pass=${pass}` : ""
    const data = await fetch(`/api/app/powder?limit=3${query}`).then((r) => r.json()).catch(() => null)
    const [top, ...rest] = data?.resorts || []
    if (!top || !this.hasSampleTitleTarget) return
    const inches = Math.round(Number(top.next_7_days_in) || 0)
    if (inches < 2) return
    this.sampleTitleTarget.textContent = `${top.name}: ${inches}" of snow this week`
    const also = rest.filter((r) => Number(r.next_7_days_in) >= 2).map((r) => `${r.name} ${Math.round(Number(r.next_7_days_in))}"`)
    this.sampleBodyTarget.textContent = also.length ? `Also: ${also.join(", ")}. Tap for places to stay.` : "Tap for the forecast and places to stay."
  }

  afterAlerts() {
    if (this.alertsDone) return
    this.alertsDone = true
    navigator.geolocation ? this.show("location") : this.goal()
  }

  // Asks the phone for location once. Yes: the Near me page opens sorted by distance. No: carry on.
  locate() {
    this.locateTarget.disabled = true
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const lat = Math.round(pos.coords.latitude * 100) / 100, lon = Math.round(pos.coords.longitude * 100) / 100
        try { localStorage.setItem(NEAR, JSON.stringify({ lat, lon, at: Date.now() })) } catch (e) {}
        window.posthog?.capture?.("welcome_location", { outcome: "granted" })
        this.located = true
        this.goal()
      },
      () => { window.posthog?.capture?.("welcome_location", { outcome: "denied" }); this.goal() },
      { timeout: 15000, maximumAge: 600000 }
    )
  }

  goal() { this.show("goal") }

  choose(event) {
    const goal = event.currentTarget.dataset.goal
    window.posthog?.capture?.("welcome_goal", { goal, located: !!this.located })
    if (goal === "home") {
      this.homeFormTarget.classList.remove("hidden")
      this.homeInputTarget.focus()
      return
    }
    // Located: the Near me page opens sorted by distance, so the powder close to them comes first.
    this.finish(goal === "crew" ? "/crew/new" : (this.located ? "/ski-resorts-near-me" : "/"))
  }

  // Same matching as the homepage search: an exact pick from the list jumps on change; a partial name on Go.
  pickHome(event) {
    if (event.type === "submit") event.preventDefault()
    const query = this.homeInputTarget.value.trim().toLowerCase()
    if (!query) return
    const options = Array.from(this.element.querySelectorAll("#welcome-resorts option"))
    const match = options.find((o) => o.value.toLowerCase() === query) || (event.type === "submit" &&
      (options.find((o) => o.value.toLowerCase().startsWith(query)) || options.find((o) => o.value.toLowerCase().includes(query))))
    if (!match) return
    window.posthog?.capture?.("welcome_home", { resort: match.dataset.slug })
    this.finish(`/resorts/${match.dataset.slug}`)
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
