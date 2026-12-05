import { Controller } from "@hotwired/stimulus"

// Carries a crew from Safari into the app without typing a link.
//   copy:  Safari's "Get it" button copies a link to your own spot (a claim link) on the way to the App Store.
//   paste: the app's Crew tab reads it back ("Allow Paste?") and opens the crew as you. A plain crew link
//          (pasted from a text) opens that crew's "Which one is you?".
const CREW = /snowway\.app\/crew\/[a-z0-9]{8}(\/claim\?key=[^\s]+)?/i

export default class extends Controller {
  static targets = ["input", "status"]
  static values = { url: String }

  copy() {
    navigator.clipboard?.writeText?.(this.urlValue).catch(() => {})
    window.posthog?.capture?.("crew_get_app", { page: location.pathname })
  }

  async paste() {
    let text = ""
    try { text = await navigator.clipboard.readText() } catch (_) {}
    const link = text.match(CREW)?.[0]
    if (!link) {
      this.statusTarget.textContent = "No crew link copied. Copy it from your texts, then tap Paste again."
      this.statusTarget.hidden = false
      return
    }
    window.snowwayApp?.haptic?.("success")
    this.inputTarget.value = `https://${link}`
    this.element.requestSubmit()
  }
}
