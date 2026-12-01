import { Controller } from "@hotwired/stimulus"

// "My mountains": resorts a visitor stars, one of them marked as home. Kept on the phone (localStorage), like the pass.
// On a resort page (mode "toggle") it shows Add to my mountains / Make this my home mountain.
// On the app home (mode "list") it shows the home mountain first, then the other starred resorts, with 7-day snow.
const LIST = "snowway_mountains"
const HOME = "snowway_home"

export const mountains = () => { try { return JSON.parse(localStorage.getItem(LIST)) || [] } catch { return [] } }
export const home = () => localStorage.getItem(HOME)

export default class extends Controller {
  static targets = ["star", "starLabel", "home", "homeLabel", "items", "empty", "suggestions", "addLink"]
  static values = { mode: String, slug: String, name: String, suggestions: Object }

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
    if (!slugs.length) {
      this.addLinkTarget.classList.add("hidden")
      this.itemsTarget.replaceChildren()
      this.renderSuggestions()
      this.emptyTarget.classList.remove("hidden")
      return
    }
    this.emptyTarget.classList.add("hidden")
    this.addLinkTarget.classList.remove("hidden")
    const data = await fetch(`/api/app/mine?slugs=${encodeURIComponent(slugs.join(","))}`).then((r) => r.json()).catch(() => null)
    if (!data?.resorts) return
    // Home first, then the deepest week first, like a weather app's saved places.
    const rows = data.resorts.sort((a, b) => (b.slug === homeSlug) - (a.slug === homeSlug) || b.next_7_days_in - a.next_7_days_in)
    const max = Math.max(6, ...rows.map((r) => r.next_7_days_in))
    this.itemsTarget.replaceChildren(...rows.map((r) => this.row(r, r.slug === homeSlug, max)))
  }

  row(r, isHome, max) {
    const el = (tag, cls, text) => { const e = document.createElement(tag); if (cls) e.className = cls; if (text != null) e.textContent = text; return e }
    const li = el("li")
    const a = el("a", "flex items-center gap-3 py-3 no-underline text-white")
    a.href = `/resorts/${r.slug}`
    const left = el("div", "flex-1 min-w-0")
    const top = el("div", "flex items-center gap-2")
    top.append(el("span", "font-semibold truncate", r.name))
    if (isHome) top.append(el("span", "shrink-0 rounded-full bg-amber-400/15 text-amber-300 text-[11px] font-bold uppercase tracking-wider px-2 py-0.5", "Home"))
    if (r.next_7_days_in >= 6) top.append(el("span", "shrink-0 rounded-full bg-cyan-400/15 text-cyan-300 text-[11px] font-bold uppercase tracking-wider px-2 py-0.5", "Powder"))
    const sub = el("p", "text-xs text-slate-400 truncate mt-0.5",
      [ r.region, r.next_3_days_in > 0 ? `${r.next_3_days_in}" next 3 days` : null, r.temp_f != null ? `${r.temp_f}°F` : null ].filter(Boolean).join(" · "))
    const bar = el("div", "mt-1.5 h-1 rounded-full bg-slate-700/70 overflow-hidden")
    const fill = el("div", "h-full rounded-full bg-cyan-400")
    fill.style.width = `${Math.max(3, Math.round((r.next_7_days_in / max) * 100))}%`
    bar.append(fill)
    left.append(top, sub, bar)
    const right = el("div", "shrink-0 text-right")
    right.append(el("span", "block text-2xl font-extrabold text-cyan-300 leading-none", `${r.next_7_days_in}"`), el("span", "block text-[11px] text-slate-400 mt-1", "7-day"))
    a.append(left, right)
    li.append(a)
    return li
  }

  // One tap to follow a mountain: the snowiest ones this week on the pass this phone picked.
  renderSuggestions() {
    const pass = localStorage.getItem("snowway_pass")
    const picks = this.suggestionsValue[pass] || this.suggestionsValue.none || []
    this.suggestionsTarget.replaceChildren(...picks.map((p) => {
      const b = document.createElement("button")
      b.type = "button"
      b.className = "inline-flex items-center gap-1.5 rounded-full border border-slate-600 bg-slate-900/40 hover:border-cyan-400 px-4 py-2.5 text-sm font-semibold text-slate-100 cursor-pointer"
      const plus = document.createElement("span"); plus.className = "text-cyan-300 text-base leading-none"; plus.textContent = "+"; plus.setAttribute("aria-hidden", "true")
      b.append(plus, document.createTextNode(p.name)); b.setAttribute("aria-label", `Add ${p.name} to my mountains`)
      b.addEventListener("click", () => {
        this.save([ ...mountains(), p.slug ], home())
        window.snowwayApp?.haptic?.("light")
        window.posthog?.capture?.("mountain_added", { resort: p.slug, placement: "suggestion" })
      })
      return b
    }))
  }

  // "+ Add" jumps to the resort search right above, ready to type.
  focusSearch() {
    const input = document.getElementById("resort-search")
    if (!input) return (window.location.href = "/resorts")
    input.scrollIntoView({ behavior: "smooth", block: "center" })
    input.focus()
  }
}
