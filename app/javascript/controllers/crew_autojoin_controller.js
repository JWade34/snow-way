import { Controller } from "@hotwired/stimulus"

// A friend opening a crew invite joins it right away, before they can wander off to the App Store.
// Link-preview fetchers never run this, so they never join. Without JavaScript the button still works.
export default class extends Controller {
  connect() {
    if (this.done) return
    this.done = true
    this.element.requestSubmit()
  }
}
