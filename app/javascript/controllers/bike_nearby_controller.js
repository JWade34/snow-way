import { Controller } from "@hotwired/stimulus"

// Bike parks near me: sorts parks by straight-line distance in the browser. Nothing is sent to the server.
// Shares the saved spot with the ski "Near me" page (localStorage snowway_near_me), so either page fills the other.
const KEY = "snowway_near_me"

export default class extends Controller {
  static targets = ["status", "results", "prompt"]
  static values = { parks: Array, base: { type: String, default: "/bike-parks/" }, noun: { type: String, default: "bike parks" }, unit: { type: String, default: "day" } }

  connect() {
    try {
      const saved = JSON.parse(localStorage.getItem(KEY) || "null")
      if (saved && Date.now() - saved.at < 7 * 864e5) return this.render(saved.lat, saved.lon)
    } catch (e) {}
    // iPhone app: opening Near me is the ask, so go straight to the phone's own location prompt (Apple 5.1.1).
    if (window.Capacitor?.isNativePlatform?.()) this.locate()
  }

  locate() {
    if (!navigator.geolocation) { this.statusTarget.textContent = "Your browser doesn't support location. Pick a state below."; return }
    this.statusTarget.textContent = `Finding ${this.nounValue} near you…`
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const lat = Math.round(pos.coords.latitude * 100) / 100, lon = Math.round(pos.coords.longitude * 100) / 100
        try { localStorage.setItem(KEY, JSON.stringify({ lat, lon, at: Date.now() })) } catch (e) {}
        this.render(lat, lon)
        window.posthog?.capture?.("near_me_located", { list: this.nounValue })
        window.snowwayApp?.haptic?.("success")
      },
      () => { this.statusTarget.textContent = "Location wasn't shared. Pick a state below instead." },
      { timeout: 15000, maximumAge: 600000 }
    )
  }

  render(lat, lon) {
    const nearest = this.parksValue
      .map((p) => ({ ...p, mi: this.miles(lat, lon, p.la, p.lo) }))
      .sort((a, b) => a.mi - b.mi)
      .slice(0, 12)
    this.statusTarget.textContent = `The ${nearest.length} closest ${this.nounValue} (straight-line miles).`
    if (this.hasPromptTarget) this.promptTarget.classList.add("hidden")
    this.resultsTarget.innerHTML = nearest.map((p) => `
      <li><a href="${this.baseValue}${encodeURIComponent(p.s)}" class="flex justify-between gap-3 bg-slate-800/50 hover:bg-slate-700/50 border border-slate-700 hover:border-cyan-500 rounded-lg px-4 py-3 transition">
        <span><span class="font-semibold">${this.escape(p.n)}</span><span class="block text-xs text-slate-400">${this.escape(p.r)} · ~${p.mi} mi${p.t ? " · " + this.escape(p.t) : ""}</span></span>
        ${p.p ? `<span class="text-cyan-300 font-bold self-center">${this.escape(p.p)} <span class="text-xs text-slate-400 font-normal">${this.escape(this.unitValue)}</span></span>` : ""}
      </a></li>`).join("")
  }

  miles(lat1, lon1, lat2, lon2) {
    const rad = Math.PI / 180
    const a = Math.sin(((lat2 - lat1) * rad) / 2) ** 2 + Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(((lon2 - lon1) * rad) / 2) ** 2
    return Math.round(3958.8 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)))
  }

  escape(s) { const d = document.createElement("div"); d.textContent = String(s ?? ""); return d.innerHTML }
}
