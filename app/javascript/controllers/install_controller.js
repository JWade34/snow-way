import { Controller } from "@hotwired/stimulus"

// "Get the app" buttons. Chrome and Android show the browser's own install dialog. iPhone and iPad go to the
// App Store once the app is listed (app-store value, from APP_STORE_ID), otherwise to /app for the two-tap
// Add to Home Screen steps. Hidden once installed, and inside the iPhone app.
export default class extends Controller {
  static targets = ["button", "ios"]
  static values = { placement: String, appStore: String, yieldToBanner: Boolean }

  connect() {
    this.refresh = this.refresh.bind(this)
    document.addEventListener("snowway:installable", this.refresh)
    document.addEventListener("snowway:installed", this.refresh)
    this.refresh()
  }

  disconnect() {
    document.removeEventListener("snowway:installable", this.refresh)
    document.removeEventListener("snowway:installed", this.refresh)
  }

  get app() { return window.snowwayApp || { prompt: null, standalone: () => false } }

  get ios() {
    const ua = navigator.userAgent
    return /iPhone|iPad|iPod/.test(ua) || (ua.includes("Macintosh") && navigator.maxTouchPoints > 1)
  }

  // Safari on iPhone shows Apple's own Smart App Banner (one-tap Get) once the app is listed, so a header button would
  // just repeat it. Chrome, Firefox and in-app browsers (Instagram, Facebook, Google) on iPhone get no banner and keep it.
  // Safari doesn't tell the page when someone closes its banner, so the button comes back on a later day's visit:
  // by then the visitor has ignored or closed Apple's banner.
  get safariBanner() {
    return this.ios && !!this.appStoreValue && this.firstDay &&
      !/CriOS|FxiOS|EdgiOS|OPiOS|GSA|FBAN|FBAV|Instagram|Line\/|Twitter|TikTok|Snapchat|Pinterest/.test(navigator.userAgent)
  }

  get firstDay() {
    try {
      const today = new Date().toISOString().slice(0, 10)
      const first = localStorage.getItem("snowway_first_day") || (localStorage.setItem("snowway_first_day", today), today)
      return first === today
    } catch { return true }
  }

  refresh() {
    const show = !this.app.standalone() && (this.app.prompt || this.ios) && !(this.yieldToBannerValue && this.safariBanner)
    this.buttonTargets.forEach((b) => {
      b.classList.toggle("hidden", !show)
      if (this.ios && this.appStoreValue) b.setAttribute("href", this.appStoreValue)
    })
    this.iosTargets.forEach((el) => el.classList.toggle("hidden", !(this.ios && !this.app.standalone())))
  }

  async install(event) {
    const prompt = this.app.prompt
    window.posthog?.capture?.("app_install_click", { page: window.location.pathname, placement: this.placementValue, prompt: !!prompt, app_store: this.ios && !!this.appStoreValue })
    if (this.ios && this.appStoreValue) return // the link goes to the App Store
    if (!prompt) return // falls through to the link's href (/app) on iPhone
    event.preventDefault()
    prompt.prompt()
    const { outcome } = await prompt.userChoice
    window.posthog?.capture?.("app_install_choice", { outcome, placement: this.placementValue })
    window.snowwayApp.prompt = null
    this.refresh()
  }
}
