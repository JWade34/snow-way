import { Controller } from "@hotwired/stimulus"

// Mountain bike tire pressure calculator. The tables come from app/models/tire_pressure.rb (data-tire-pressure-data-value).
export default class extends Controller {
  static targets = ["weight", "unit", "style", "tubes", "wet", "result", "detail"]
  static values = { data: Object }

  connect() { this.calculate() }

  bandIndex(bands, kg) {
    const i = bands.findIndex(([, hi]) => hi === null || kg < hi)
    return i === -1 ? bands.length - 1 : i
  }

  calculate() {
    const d = this.dataValue
    const raw = parseFloat(this.weightTarget.value)
    if (!raw || raw < 20) { this.resultTarget.textContent = "Enter your weight"; this.detailTarget.textContent = ""; return }
    const kg = this.unitTarget.value === "kg" ? raw : raw * 0.4536
    const style = this.styleTarget.value
    let front, rear
    if (style === "xc") {
      front = rear = Math.round(d.xcPsi[this.bandIndex(d.xcKgBands, kg)])
    } else {
      [front, rear] = d.styles[style][this.bandIndex(d.kgBands, kg)]
    }
    const tubes = this.tubesTarget.value === "tubes"
    const wet = this.wetTarget.checked
    const adjust = (tubes ? d.tubesAdd : 0) - (wet ? d.wetSubtract : 0)
    front += adjust; rear += adjust
    const s = d.step
    this.resultTarget.textContent = `${front} psi front, ${rear} psi rear`
    const notes = [`Try ${front - s} to ${front + s} psi front and ${rear - s} to ${rear + s} psi rear, changing ${s} psi at a time.`]
    if (style === "xc") notes.push("Many riders run the front a little lower than the rear.")
    if (tubes) notes.push(`Includes ${d.tubesAdd} psi extra for inner tubes.`)
    if (wet) notes.push(`Includes ${d.wetSubtract} psi less for wet or loose trails.`)
    notes.push("Never go above the maximum on your tire or rim.")
    this.detailTarget.textContent = notes.join(" ")
  }
}
