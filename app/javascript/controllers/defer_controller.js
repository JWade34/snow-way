import { Controller } from "@hotwired/stimulus"

// Puts a <template>'s contents into the page after load. Used for UI that only matters once JavaScript knows the
// browser's state (phone notification on/off/blocked messages), so the same hidden sentences aren't in every page's HTML.
export default class extends Controller {
  connect() {
    const template = this.element.querySelector(":scope > template")
    if (template) this.element.replaceWith(template.content.cloneNode(true))
  }
}
