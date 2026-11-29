import { Controller } from "@hotwired/stimulus"

// "Share this storm": one tap opens the phone's share sheet with a ready-made message and the link (its preview
// uses the page's forecast card). Without a share sheet (desktops, Android's in-app browser): text a friend on
// phones, copy the link everywhere. Nothing is sent automatically.
export default class extends Controller {
  static targets = ["native", "sms", "copyLabel"]
  static values = { url: String, text: String, placement: String }

  connect() {
    const sheet = !!navigator.share
    const phone = /iPhone|iPad|iPod|Android/i.test(navigator.userAgent)
    this.nativeTargets.forEach((el) => { el.hidden = !sheet })
    this.smsTargets.forEach((el) => { el.hidden = sheet || !phone })
  }

  capture(method) {
    window.posthog?.capture?.("share", { method, placement: this.placementValue, page: window.location.pathname })
  }

  track(event) { this.capture(event.currentTarget.dataset.method) }

  async share() {
    this.capture("share_sheet")
    window.snowwayApp?.haptic?.("light")
    try { await navigator.share({ title: document.title, text: this.textValue, url: this.urlValue }) } catch (_) {}
  }

  async copy() {
    this.capture("copy")
    const label = this.copyLabelTarget.textContent
    try {
      await navigator.clipboard.writeText(`${this.textValue} ${this.urlValue}`)
      this.copyLabelTarget.textContent = "Copied"
      window.snowwayApp?.haptic?.("success")
      setTimeout(() => { this.copyLabelTarget.textContent = label }, 2000)
    } catch (_) { this.copyLabelTarget.textContent = this.urlValue }
  }
}
