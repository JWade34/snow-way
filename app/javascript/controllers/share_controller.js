import { Controller } from "@hotwired/stimulus"

// "Share this storm": one tap opens the phone's share sheet with a ready-made message and the link (its preview
// uses the page's forecast card). With an image value (a ShareCard), phones that can share files send the picture
// itself with the message. Without a share sheet (desktops, Android's in-app browser): text a friend on phones,
// copy the link everywhere. Nothing is sent automatically.
export default class extends Controller {
  static targets = ["native", "sms", "copyLabel", "save"]
  static values = { url: String, text: String, placement: String, image: String, withLink: { type: Boolean, default: true } }

  connect() {
    const sheet = !!navigator.share || !!this.nativeImageShare
    const phone = /iPhone|iPad|iPod|Android/i.test(navigator.userAgent)
    this.nativeTargets.forEach((el) => { el.hidden = !sheet })
    this.smsTargets.forEach((el) => { el.hidden = sheet || !phone })
    // In the phone apps a plain link to the PNG opens it full screen with no way back. The Share button already
    // sends the picture, and the share sheet has Save Image, so the link is hidden there.
    if (window.Capacitor?.isNativePlatform?.()) this.saveTargets.forEach((el) => { el.hidden = true })
    // Fetch the picture before the tap: Safari opens the share sheet only right after a tap, so it can't wait for a download.
    if (this.imageValue && navigator.canShare && "IntersectionObserver" in window) {
      this.observer = new IntersectionObserver((entries) => {
        if (entries.some((e) => e.isIntersecting)) { this.prefetch(); this.observer.disconnect() }
      })
      this.observer.observe(this.element)
    }
  }

  disconnect() { this.observer?.disconnect() }

  prefetch() {
    this.file ||= fetch(this.imageValue)
      .then((r) => (r.ok ? r.blob() : null))
      .then((blob) => {
        if (!blob) return null
        const file = new File([blob], this.imageValue.split("/").pop().split("?")[0], { type: "image/png" })
        return navigator.canShare({ files: [file] }) ? file : null
      })
      .catch(() => null)
    return this.file
  }

  capture(method) {
    window.posthog?.capture?.("share", { method, placement: this.placementValue, page: window.location.pathname })
    window.snowwayTally?.("share", this.placementValue || "share")
  }

  track(event) { this.capture(event.currentTarget.dataset.method) }

  // App build 1.0.2+ shares the picture natively (the web view can't always hand iOS a file).
  get nativeImageShare() {
    return this.imageValue && window.Capacitor?.PluginHeaders?.find((h) => h.name === "SnowWay")?.methods?.some((m) => m.name === "shareImage")
  }

  // The words that go with the picture. Without the link when the link's preview would be the same picture again.
  get pictureText() { return this.withLinkValue ? `${this.textValue} ${this.urlValue}` : this.textValue }

  async share() {
    window.snowwayApp?.haptic?.("light")
    if (this.nativeImageShare) {
      this.capture("image_native")
      const plugin = window.Capacitor?.Plugins?.SnowWay
      try { return await plugin.shareImage({ url: this.imageValue, text: this.pictureText }) } catch (_) {}
    }
    const file = this.file ? await this.file : null
    if (file) {
      this.capture("image")
      try { return await navigator.share({ files: [file], text: this.pictureText }) } catch (e) {
        if (e?.name === "AbortError") return // they closed the sheet
        window.posthog?.capture?.("share_failed", { error: e?.name, placement: this.placementValue }) // picture refused: send the link instead
      }
    }
    this.capture("share_sheet")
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
