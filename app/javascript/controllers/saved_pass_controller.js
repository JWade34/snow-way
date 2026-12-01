import { Controller } from "@hotwired/stimulus"

// Crew pass pickers start on the pass this phone already chose (welcome screen, pass strip or alerts), so joining
// or starting a crew is one tap less. Picking one here saves it for the rest of the app too.
export default class extends Controller {
  connect() {
    if (this.element.querySelector("input[name=pass]:checked")) return
    let saved
    try { saved = localStorage.getItem("snowway_pass") } catch { return }
    const input = saved && this.element.querySelector(`input[name=pass][value="${CSS.escape(saved)}"]`)
    if (input) input.checked = true
  }

  save(event) {
    if (event.target.name !== "pass") return
    try { localStorage.setItem("snowway_pass", event.target.value) } catch {}
  }
}
