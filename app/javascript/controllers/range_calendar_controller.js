import { Controller } from "@hotwired/stimulus"

// Trip dates on one calendar: tap the first day, then the last. Past days and trips over `max` days are off.
// Writes ISO dates into the starts_on / ends_on inputs and submits the form once both days are picked.
export default class extends Controller {
  static targets = ["grid", "month", "start", "end", "label"]
  static values = { min: String, max: { type: Number, default: 14 } }

  connect() {
    this.today = this.parse(this.minValue)
    this.from = this.startTarget.value ? this.parse(this.startTarget.value) : null
    this.to = this.endTarget.value ? this.parse(this.endTarget.value) : null
    const first = this.from || this.today
    this.view = new Date(first.getFullYear(), first.getMonth(), 1)
    this.render()
  }

  prev() { this.view = new Date(this.view.getFullYear(), this.view.getMonth() - 1, 1); this.render() }
  next() { this.view = new Date(this.view.getFullYear(), this.view.getMonth() + 1, 1); this.render() }

  pick(e) {
    const day = this.parse(e.currentTarget.dataset.date)
    if (!this.from || this.to || day < this.from) { this.from = day; this.to = null }
    else if (this.days(this.from, day) > this.maxValue) { this.from = day; this.to = null }
    else { this.to = day }
    this.render()
    if (this.to) this.element.closest("form")?.requestSubmit() // both days picked: show the picks
  }

  render() {
    const y = this.view.getFullYear(), m = this.view.getMonth()
    this.monthTarget.textContent = this.view.toLocaleDateString("en-US", { month: "long", year: "numeric" })
    const lead = new Date(y, m, 1).getDay(), count = new Date(y, m + 1, 0).getDate()
    const cells = ["S", "M", "T", "W", "T", "F", "S"].map((d) => `<div class="text-center text-xs font-bold text-slate-500 py-1" aria-hidden="true">${d}</div>`)
    for (let i = 0; i < lead; i++) cells.push("<div></div>")
    for (let d = 1; d <= count; d++) {
      const date = new Date(y, m, d), iso = this.iso(date)
      const past = date < this.today
      const tooFar = this.from && !this.to && date > this.from && this.days(this.from, date) > this.maxValue
      const end = (this.from && +date === +this.from) || (this.to && +date === +this.to)
      const inside = this.from && this.to && date > this.from && date < this.to
      const css = end ? "bg-cyan-400 text-slate-900 font-extrabold" : inside ? "bg-cyan-400/20 text-white" : (past || tooFar) ? "text-slate-600" : "text-slate-200 hover:bg-slate-700"
      const label = date.toLocaleDateString("en-US", { weekday: "long", month: "long", day: "numeric" })
      cells.push(`<button type="button" data-date="${iso}" data-action="range-calendar#pick" ${past || tooFar ? "disabled" : ""} aria-pressed="${!!(end || inside)}" aria-label="${label}"
        class="h-11 rounded-lg text-sm font-semibold ${css} ${past || tooFar ? "cursor-default" : "cursor-pointer"}">${d}</button>`)
    }
    this.gridTarget.innerHTML = cells.join("")

    this.startTarget.value = this.from ? this.iso(this.from) : ""
    this.endTarget.value = this.to ? this.iso(this.to) : ""
    const fmt = (d) => d.toLocaleDateString("en-US", { month: "short", day: "numeric" })
    this.labelTarget.textContent = !this.from ? "Tap your first day" : !this.to ? `${fmt(this.from)} to ... tap your last day` : `${fmt(this.from)} to ${fmt(this.to)} · ${this.days(this.from, this.to) + 1} days. Finding picks...`
  }

  parse(s) { const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d) }
  iso(d) { return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}` }
  days(a, b) { return Math.round((b - a) / 86400000) }
}
