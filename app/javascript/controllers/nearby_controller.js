import { Controller } from "@hotwired/stimulus"

// Lists the closest resorts to the visitor. Location is used only in the browser; nothing is sent to the server.
// The last spot is kept in this browser (localStorage) so the list shows right away next time.
const KEY = "snowway_near_me"

export default class extends Controller {
  static targets = ["status", "results", "prompt", "again", "place"]
  static values = { resorts: Array, hubs: Array }

  connect() {
    try {
      const saved = JSON.parse(localStorage.getItem(KEY) || "null")
      if (saved && Date.now() - saved.at < 7 * 864e5) return this.render(saved.lat, saved.lon, saved.label ? `Near ${saved.label}: ` : "")
    } catch (e) {}
    // iPhone app: opening Near me is the ask, so go straight to the phone's own location prompt (Apple 5.1.1).
    if (window.Capacitor?.isNativePlatform?.()) this.locate()
  }

  // First tap: may use a recent location. "Update location": always asks the phone for a fresh one.
  locate(event) {
    const refresh = !!event?.currentTarget?.dataset?.refresh
    if (!navigator.geolocation) { this.statusTarget.textContent = "Your browser doesn't support location. Pick a city below."; return }
    this.statusTarget.textContent = refresh ? "Getting your current location…" : "Finding resorts near you…"
    if (this.hasAgainTarget) this.againTarget.classList.add("hidden")
    navigator.geolocation.getCurrentPosition(
      (pos) => {
        const lat = Math.round(pos.coords.latitude * 100) / 100, lon = Math.round(pos.coords.longitude * 100) / 100
        try { localStorage.setItem(KEY, JSON.stringify({ lat, lon, at: Date.now() })) } catch (e) {}
        this.render(lat, lon, refresh ? "Updated just now. " : "")
        if (!refresh) this.statusTarget.scrollIntoView({ behavior: "smooth", block: "start" })
        window.snowwayApp?.haptic?.("success")
      },
      () => {
        this.statusTarget.textContent = "Location wasn't shared. Pick a city below instead."
        if (this.hasAgainTarget) this.againTarget.classList.remove("hidden")
      },
      { timeout: 15000, maximumAge: refresh ? 0 : 600000, enableHighAccuracy: refresh }
    )
  }

  // "Planning a trip somewhere else?": a resort or city name instead of the phone's location (e.g. Vail from Texas).
  search(event) {
    event.preventDefault()
    const q = this.placeTarget.value.trim().toLowerCase()
    if (!q) return
    const places = [
      ...this.hubsValue.map((h) => ({ name: h.n, la: h.la, lo: h.lo })),
      ...this.resortsValue.map((r) => ({ name: r.n, la: r.la, lo: r.lo }))
    ]
    const hit = places.find((p) => p.name.toLowerCase() === q) ||
                places.find((p) => p.name.toLowerCase().startsWith(q)) ||
                places.find((p) => p.name.toLowerCase().includes(q))
    if (!hit) { this.statusTarget.textContent = `Couldn't find "${this.placeTarget.value.trim()}". Try a resort like Vail or a city like Denver.`; return }
    try { localStorage.setItem(KEY, JSON.stringify({ lat: hit.la, lon: hit.lo, at: Date.now(), label: hit.name })) } catch (e) {}
    this.placeTarget.blur()
    this.render(hit.la, hit.lo, `Near ${hit.name}: `)
    window.snowwayApp?.haptic?.("success")
    window.posthog?.capture?.("near_me_search", { place: hit.name })
  }

  render(lat, lon, note = "") {
    const nearest = this.resortsValue
      .map((r) => ({ ...r, mi: this.miles(lat, lon, r.la, r.lo) }))
      .sort((a, b) => a.mi - b.mi)
      .slice(0, 12)
    const line = `the ${nearest.length} closest resorts (straight-line miles).`
    const cap = (t) => t.charAt(0).toUpperCase() + t.slice(1)
    this.statusTarget.textContent = note.endsWith(": ") ? note + line : note + cap(line)
    if (this.hasPromptTarget) this.promptTarget.classList.add("hidden")
    if (this.hasAgainTarget) this.againTarget.classList.remove("hidden")
    this.resultsTarget.innerHTML = nearest.map((r) => `
      <li><a href="/resorts/${r.s}" class="flex justify-between gap-3 bg-slate-800/50 hover:bg-slate-700/50 border border-slate-700 hover:border-cyan-500 rounded-lg px-4 py-3 transition">
        <span><span class="font-semibold">${this.nameWithStar(r)}</span><span class="block text-xs text-slate-400">${this.escape(r.r)} · ~${r.mi} mi${r.p ? " · " + this.escape(r.p) : ""}</span></span>
        <span class="text-cyan-300 font-bold self-center">${r.t}" <span class="text-xs text-slate-400 font-normal">7-day</span></span>
      </a></li>`).join("")
  }

  // The name with the star glued to its last word, so the star never wraps onto its own line (like name_with_star).
  nameWithStar(r) {
    const words = String(r.n).split(" "), last = words.pop()
    return `${words.length ? this.escape(words.join(" ")) + " " : ""}<span class="whitespace-nowrap">${this.escape(last)}${this.star(r)}</span>`
  }

  // Same star as shared/_fav_star (phone apps only; CSS hides it on the website).
  star(r) {
    const n = this.escape(r.n), s = this.escape(r.s)
    return `<span data-controller="favorite" data-favorite-slug-value="${s}" data-favorite-name-value="${n}"
      
      role="button" tabindex="0" aria-pressed="false" aria-label="Add ${n} to my mountains" class="fav-star hidden"><span aria-hidden="true">☆</span></span>`
  }

  miles(lat1, lon1, lat2, lon2) {
    const rad = Math.PI / 180
    const a = Math.sin(((lat2 - lat1) * rad) / 2) ** 2 + Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(((lon2 - lon1) * rad) / 2) ** 2
    return Math.round(3958.8 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)))
  }

  escape(s) { return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c])) }
}
