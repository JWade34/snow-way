import { Controller } from "@hotwired/stimulus"

// Snow forecast map: one dot per resort, colored and sized by 7-day forecast snow.
// Leaflet loads only on this page (dynamic import), so other pages don't pay for it.
const COLORS = [ [ 24, "#e879f9" ], [ 12, "#6366f1" ], [ 6, "#0ea5e9" ], [ 3, "#22d3ee" ], [ 0.05, "#a5f3fc" ] ]

export default class extends Controller {
  static targets = [ "map" ]
  static values = { points: Array }

  async connect() {
    const L = await import("leaflet")
    const map = L.map(this.mapTarget, { scrollWheelZoom: false, worldCopyJump: true, zoomControl: true })
    L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
      maxZoom: 12,
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
    }).addTo(map)

    const dots = [ ...this.pointsValue ].sort((a, b) => a.i - b.i) // biggest totals drawn last, on top
    dots.forEach((p) => {
      const color = (COLORS.find(([ min ]) => p.i >= min) || [ 0, "#475569" ])[1]
      const radius = p.i > 0 ? Math.min(5 + Math.sqrt(p.i) * 2.2, 18) : 4
      L.circleMarker([ p.a, p.o ], { radius, color: "#0f172a", weight: 1, fillColor: color, fillOpacity: 0.9 })
        .bindPopup(`<strong>${this.escape(p.n)}</strong><br>${this.escape(p.p || "")}<br>${p.i.toFixed(1)}" in the next 7 days<br><a href="/resorts/${encodeURIComponent(p.s)}">Full forecast</a>`)
        .addTo(map)
    })
    map.fitBounds([ [ 30, -125 ], [ 51, -67 ] ]) // North America first; drag or zoom out for the rest of the world
    this.map = map
  }

  disconnect() {
    this.map?.remove()
  }

  escape(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c])
  }
}
