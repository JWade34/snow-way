import { Controller } from "@hotwired/stimulus"

// The small star after resort names in the phone apps: tap to add or remove the resort from My mountains (the same
// list my_mountains_controller.js reads). It lives inside row links, so the tap never opens the resort.
const LIST = "snowway_mountains"
const HOME = "snowway_home"
const list = () => { try { return JSON.parse(localStorage.getItem(LIST)) || [] } catch { return [] } }

export default class extends Controller {
  static values = { slug: String, name: String }

  connect() {
    this.onChange = () => this.render()
    this.onClick = (e) => this.toggle(e)
    this.onKey = (e) => this.key(e)
    window.addEventListener("snowway:mountains-changed", this.onChange)
    // Listen on the star itself, in the capture phase, so the tap is handled before the row's link sees it.
    this.element.addEventListener("click", this.onClick, true)
    this.element.addEventListener("keydown", this.onKey)
    this.render()
  }

  disconnect() {
    window.removeEventListener("snowway:mountains-changed", this.onChange)
    this.element.removeEventListener("click", this.onClick, true)
    this.element.removeEventListener("keydown", this.onKey)
  }

  toggle(event) {
    event.preventDefault()
    event.stopPropagation()
    const slug = this.slugValue, now = list(), on = now.includes(slug)
    localStorage.setItem(LIST, JSON.stringify(on ? now.filter((s) => s !== slug) : [ ...now, slug ]))
    if (on && localStorage.getItem(HOME) === slug) localStorage.removeItem(HOME)
    window.dispatchEvent(new CustomEvent("snowway:mountains-changed"))
    window.snowwayApp?.haptic?.(on ? "light" : "success")
    window.posthog?.capture?.(on ? "mountain_removed" : "mountain_added", { resort: slug, placement: "star" })
  }

  key(event) { if (event.key === "Enter" || event.key === " ") this.toggle(event) }

  render() {
    const on = list().includes(this.slugValue)
    this.element.setAttribute("aria-pressed", on)
    this.element.setAttribute("aria-label", `${on ? "Remove" : "Add"} ${this.nameValue} ${on ? "from" : "to"} my mountains`)
    this.element.firstElementChild.textContent = on ? "★" : "☆"
    this.element.classList.toggle("is-on", on)
  }
}
