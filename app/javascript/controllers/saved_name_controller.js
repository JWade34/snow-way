import { Controller } from "@hotwired/stimulus"

// Crew name fields start with the first name this phone used before (starting or joining another crew), so a new
// crew invite is just "I'm in". Typing a different name saves that one instead. Kept on this phone only.
const KEY = "snowway_first_name"

export default class extends Controller {
  connect() {
    if (this.element.value) return
    try { this.element.value = localStorage.getItem(KEY) || "" } catch {}
  }

  save() {
    const name = this.element.value.trim()
    try { name ? localStorage.setItem(KEY, name.slice(0, 30)) : localStorage.removeItem(KEY) } catch {}
  }
}
