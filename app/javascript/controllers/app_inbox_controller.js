import { Controller } from "@hotwired/stimulus"

// Phone apps: what did that red badge mean? Asks the server for this device's recent notifications (keyed by its
// push token) whenever the app opens or comes back. The newest unseen one shows as a "New alert" bar at the top,
// the Alerts tab gets a red dot, and the Alerts page lists them all. Opening the Alerts page counts as seeing them.
const TOKEN = "snowway_apns_token"

export default class extends Controller {
  static targets = ["banner", "link", "kind", "title", "body"]

  connect() {
    this.refresh = () => this.load()
    this.onVisible = () => { if (document.visibilityState === "visible") this.load() }
    document.addEventListener("turbo:load", this.refresh)
    document.addEventListener("visibilitychange", this.onVisible)
    this.load()
  }

  disconnect() {
    document.removeEventListener("turbo:load", this.refresh)
    document.removeEventListener("visibilitychange", this.onVisible)
  }

  get token() { return localStorage.getItem(TOKEN) }

  post(path, data) {
    return fetch(path, {
      method: "POST",
      headers: { "Content-Type": "application/json", Accept: "application/json", "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || "" },
      body: JSON.stringify({ endpoint: this.token, ...data })
    })
  }

  async load() {
    if (!this.token || this.loading) return
    this.loading = true
    try {
      const r = await this.post("/app_notifications")
      if (!r.ok) return
      const { items = [] } = await r.json()
      this.items = items
      const here = location.pathname + location.search
      // Opened by tapping the notification itself: it already brought them here, so it's seen.
      const landed = items.filter((n) => !n.seen && n.url && (n.url === here || n.url.split("?")[0] === location.pathname))
      if (landed.length) await this.markSeen(landed.map((n) => n.id))
      // On the Alerts page, what was new on arrival keeps its dot for this visit, even after it's marked seen.
      if (location.pathname !== "/notifications") this.highlight = null
      else this.highlight = new Set([ ...(this.highlight || []), ...this.unseen().map((n) => n.id) ])
      this.renderList()
      if (location.pathname === "/notifications") await this.markSeen()
      this.render()
    } catch (_) {
    } finally { this.loading = false }
  }

  unseen() { return (this.items || []).filter((n) => !n.seen) }

  render() {
    const fresh = this.unseen()
    document.querySelectorAll("[data-inbox-dot]").forEach((d) => { d.hidden = fresh.length === 0 })
    const top = fresh[0]
    if (!top || location.pathname === "/notifications") return this.hide()
    this.current = top
    this.many = fresh.length > 1
    this.kindTarget.textContent = this.many ? `${fresh.length} new alerts` : "New alert"
    this.titleTarget.textContent = top.title
    this.bodyTarget.textContent = this.many ? "Latest one. Tap to see them all." : top.body || ""
    this.bodyTarget.hidden = !this.bodyTarget.textContent
    if (this.bannerTarget.hidden) window.posthog?.capture?.("inbox_banner_shown", { tag: top.title })
    this.bannerTarget.hidden = false
  }

  hide() { this.bannerTarget.hidden = true; this.current = null }

  // The Alerts page's Recent alerts list (only on that page).
  renderList() {
    const section = document.getElementById("recent-alerts")
    const list = section?.querySelector("[data-recent-alerts-list]")
    if (!list) return
    const items = this.items || []
    section.hidden = items.length === 0
    list.replaceChildren(...items.map((n) => {
      const li = document.createElement("li")
      const a = document.createElement("a")
      a.href = n.url || "/"
      a.className = "flex items-start gap-3 rounded-xl bg-slate-800/50 border border-slate-700 hover:border-cyan-400 px-4 py-3 no-underline"
      const dot = document.createElement("span")
      dot.className = `mt-1.5 w-2 h-2 rounded-full shrink-0 ${n.seen && !this.highlight?.has(n.id) ? "bg-transparent" : "bg-cyan-400"}`
      const text = document.createElement("span")
      text.className = "min-w-0 flex-1"
      const t = document.createElement("span"); t.className = "block font-semibold text-white"; t.textContent = n.title
      const b = document.createElement("span"); b.className = "block text-sm text-slate-400"; b.textContent = n.body || ""
      const when = document.createElement("span"); when.className = "block text-xs text-slate-500 mt-0.5"; when.textContent = this.ago(n.at)
      text.append(t, b, when)
      a.append(dot, text)
      li.append(a)
      return li
    }))
  }

  ago(iso) {
    const mins = Math.max(1, Math.round((Date.now() - new Date(iso)) / 60000))
    if (mins < 60) return `${mins} min ago`
    const hrs = Math.round(mins / 60)
    if (hrs < 24) return `${hrs} hr ago`
    const days = Math.round(hrs / 24)
    return days === 1 ? "Yesterday" : `${days} days ago`
  }

  async markSeen(ids) {
    const fresh = this.unseen().filter((n) => !ids || ids.includes(n.id))
    if (!fresh.length) return
    fresh.forEach((n) => { n.seen = true })
    await this.post("/app_notifications/seen", ids ? { ids } : {}).catch(() => {})
  }

  open(event) {
    event.preventDefault()
    const n = this.current
    if (!n) return
    window.snowwayApp?.haptic?.("light")
    window.posthog?.capture?.("inbox_banner_open", { title: n.title })
    const go = this.many ? "/notifications" : n.url || "/notifications"
    if (!this.many) this.markSeen([ n.id ])
    this.hide()
    window.Turbo ? window.Turbo.visit(go) : (location.href = go)
  }

  // Closing the bar counts as seeing everything it stood for; the Alerts page still lists them.
  dismiss() {
    window.posthog?.capture?.("inbox_banner_dismiss")
    this.markSeen(this.many ? undefined : [ this.current?.id ])
    this.hide()
    document.querySelectorAll("[data-inbox-dot]").forEach((d) => { d.hidden = this.unseen().length === 0 })
  }
}
