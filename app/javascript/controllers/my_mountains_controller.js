import { Controller } from "@hotwired/stimulus"

// "My mountains": resorts a visitor stars, one of them marked as home. Kept on the phone (localStorage), like the pass.
// On a resort page (mode "toggle") it shows Add to my mountains / Make this my home mountain.
// On the app home (mode "list") it shows the home mountain first, then the other starred resorts, with 7-day snow.
const LIST = "snowway_mountains"
const HOME = "snowway_home"

export const mountains = () => { try { return JSON.parse(localStorage.getItem(LIST)) || [] } catch { return [] } }
export const home = () => localStorage.getItem(HOME)

export default class extends Controller {
  static targets = ["star", "starLabel", "home", "homeLabel", "items", "empty"]
  static values = { mode: String, slug: String, name: String }

  connect() {
    if (!window.Capacitor?.isNativePlatform?.()) return
    this.element.classList.remove("hidden")
    this.onChange = () => this.render()
    window.addEventListener("snowway:mountains-changed", this.onChange)
    this.render()
  }

  disconnect() { window.removeEventListener("snowway:mountains-changed", this.onChange) }

  save(list, homeSlug) {
    localStorage.setItem(LIST, JSON.stringify(list))
    homeSlug ? localStorage.setItem(HOME, homeSlug) : localStorage.removeItem(HOME)
    window.dispatchEvent(new CustomEvent("snowway:mountains-changed"))
  }

  toggle() {
    const list = mountains(), slug = this.slugValue
    const on = list.includes(slug)
    const next = on ? list.filter((s) => s !== slug) : [ ...list, slug ]
    this.save(next, on && home() === slug ? null : home())
    window.snowwayApp?.haptic?.("light")
    window.posthog?.capture?.(on ? "mountain_removed" : "mountain_added", { resort: slug })
  }

  makeHome() {
    const slug = this.slugValue
    const list = mountains()
    const wasHome = home() === slug
    this.save(list.includes(slug) ? list : [ slug, ...list ], wasHome ? null : slug)
    window.snowwayApp?.haptic?.("success")
    window.posthog?.capture?.(wasHome ? "home_mountain_cleared" : "home_mountain_set", { resort: slug })
  }

  render() { this.modeValue === "list" ? this.renderList() : this.renderToggle() }

  renderToggle() {
    const on = mountains().includes(this.slugValue)
    const isHome = home() === this.slugValue
    this.starLabelTarget.textContent = on ? "★ In my mountains" : "☆ Add to my mountains"
    this.starTarget.setAttribute("aria-pressed", on)
    this.homeLabelTarget.textContent = isHome ? "🏠 Home mountain" : "Make it my home mountain"
    this.homeTarget.setAttribute("aria-pressed", isHome)
  }

  async renderList() {
    const homeSlug = home()
    const slugs = [ ...new Set([ homeSlug, ...mountains() ].filter(Boolean)) ]
    if (!slugs.length) { this.emptyTarget.classList.remove("hidden"); this.itemsTarget.replaceChildren(); return }
    this.emptyTarget.classList.add("hidden")
    const data = await fetch(`/api/app/mine?slugs=${encodeURIComponent(slugs.join(","))}`).then((r) => r.json()).catch(() => null)
    if (!data?.resorts) return
    this.itemsTarget.replaceChildren(...data.resorts.map((r) => {
      const isHome = r.slug === homeSlug
      const li = document.createElement("li")
      const a = document.createElement("a")
      a.href = `/resorts/${r.slug}`
      a.className = isHome
        ? "block rounded-xl bg-slate-900/60 border border-cyan-500/40 p-4 no-underline text-white"
        : "flex justify-between gap-3 py-2 no-underline text-white"
      if (isHome) {
        const label = document.createElement("p"); label.className = "text-xs font-bold tracking-widest text-amber-300 uppercase"; label.textContent = "Home mountain"
        const row = document.createElement("div"); row.className = "flex items-baseline justify-between gap-3 mt-1"
        const name = document.createElement("span"); name.className = "text-xl font-bold"; name.textContent = r.name
        const snow = document.createElement("span"); snow.className = "text-3xl font-extrabold text-cyan-300"; snow.textContent = `${r.next_7_days_in}"`
        row.append(name, snow)
        const sub = document.createElement("p"); sub.className = "text-slate-400 text-sm mt-1"
        sub.textContent = [ "snow in the next 7 days", `${r.next_3_days_in}" in the next 3`, r.temp_f != null ? `${r.temp_f}°F now` : null ].filter(Boolean).join(" · ")
        a.append(label, row, sub)
      } else {
        const name = document.createElement("span"); name.className = "font-semibold"; name.textContent = `★ ${r.name}`
        const snow = document.createElement("span"); snow.className = "text-cyan-300 font-bold"; snow.textContent = `${r.next_7_days_in}"`
        a.append(name, snow)
      }
      li.append(a); return li
    }))
  }
}
