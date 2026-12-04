import { Controller } from "@hotwired/stimulus"

// After an email signup (or a crew email), ties this browser's PostHog profile to the person's anonymous id, so the
// same person on the website, the app and in email shows up as one profile. The id carries no email address.
export default class extends Controller {
  static values = { id: String, props: Object }

  connect() {
    if (this.idValue) window.posthog?.identify?.(this.idValue, this.propsValue || {})
    this.element.remove()
  }
}
