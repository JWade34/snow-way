import { Controller } from "@hotwired/stimulus"

// Builds the embed code for the snow forecast widget at any place (name + coordinates).
export default class extends Controller {
  static targets = ["name", "lat", "lon", "preview", "code", "error"]

  connect() { this.update() }

  update() {
    const name = this.nameTarget.value.trim().slice(0, 40) || "Snow forecast"
    const lat = parseFloat(this.latTarget.value)
    const lon = parseFloat(this.lonTarget.value)
    const ok = lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180
    this.errorTarget.hidden = ok
    if (!ok) return
    const query = new URLSearchParams({ lat: lat.toFixed(4), lon: lon.toFixed(4), name })
    const src = `https://snowway.app/embed/forecast?${query}`
    const safe = name.replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]))
    this.previewTarget.src = `/embed/forecast?${query}`
    this.codeTarget.value =
      `<iframe src="${src.replace(/&/g, "&amp;")}" title="${safe} snow forecast" width="100%" height="250" style="border:0;border-radius:12px;max-width:420px" loading="lazy"></iframe>\n` +
      `<p style="font-size:12px">${safe} snow forecast by <a href="https://snowway.app/">SnowWay</a></p>`
  }
}
