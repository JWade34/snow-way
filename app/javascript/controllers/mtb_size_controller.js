import { Controller } from "@hotwired/stimulus"

// Mountain bike size calculator. The charts come from app/models/mtb_size.rb (data-mtb-size-data-value).
export default class extends Controller {
  static targets = ["feet", "inches", "cm", "imperial", "metric", "unit", "inseam", "result", "detail", "brands"]
  static values = { data: Object }

  connect() { this.toggleUnit(); this.calculate() }

  toggleUnit() {
    const metric = this.unitTarget.value === "cm"
    this.imperialTargets.forEach((el) => el.classList.toggle("hidden", metric))
    this.metricTargets.forEach((el) => el.classList.toggle("hidden", !metric))
  }

  heightCm() {
    if (this.unitTarget.value === "cm") return Math.round(parseFloat(this.cmTarget.value) || 0)
    return Math.round(((parseInt(this.feetTarget.value) || 0) * 12 + (parseInt(this.inchesTarget.value) || 0)) * 2.54)
  }

  calculate() {
    const h = this.heightCm()
    const { general, brands } = this.dataValue
    const first = general[0], last = general[general.length - 1]
    if (h < 120 || h > 215) { this.resultTarget.textContent = "Enter your height"; this.detailTarget.textContent = ""; this.brandsTarget.replaceChildren(); return }

    const row = general.find(([, lo, hi]) => h >= lo && h < hi) || (h === last[2] ? last : null)
    if (row) {
      this.resultTarget.textContent = `${row[0]} (about ${row[3]} frame)`
    } else {
      this.resultTarget.textContent = h < first[1] ? "XS or a youth bike" : "XXL"
    }
    this.detailTarget.textContent = `Height ${h} cm. If two sizes fit, pick the smaller one for a nimble, playful bike and the bigger one for stability at speed.`

    const inseam = parseFloat(this.inseamTarget.value) || 0
    const items = brands.map((b) => {
      const fits = b.sizes.filter(([, lo, hi]) => h >= lo && h <= hi).map((s) => s[0])
      let text = fits.length ? fits.join(" or ") : "outside this chart"
      if (inseam && b.sizes[0].length > 3) {
        const legCm = this.unitTarget.value === "cm" ? inseam : inseam * 2.54
        const byLeg = b.sizes.filter((s) => legCm >= s[3] && legCm <= s[4]).map((s) => s[0])
        if (byLeg.length) text += ` (by inseam: ${byLeg.join(" or ")})`
      }
      const li = document.createElement("li")
      li.className = "flex justify-between gap-3 border-b border-slate-700/60 py-2"
      const name = document.createElement("span"); name.textContent = b.name
      const size = document.createElement("span"); size.className = "font-bold text-cyan-300 text-right"; size.textContent = text
      li.append(name, size)
      return li
    })
    this.brandsTarget.replaceChildren(...items)
  }
}
